//
//  MudraCameraSession.swift
//  Natyarambha
//

import AVFoundation
import CoreVideo
import Foundation

/// Headless front-camera capture session that delivers upright, mirrored BGRA frames to a handler.
/// There is no preview layer: the practice screen keeps its existing viewfinder and only the
/// frames are consumed for hand-landmark detection.
nonisolated final class MudraCameraSession: NSObject, @unchecked Sendable {
    typealias FrameHandler = @Sendable (CVPixelBuffer, Int) -> Void

    private let session = AVCaptureSession()

    /// Exposed so the practice screen can show a live preview of the same session.
    var captureSession: AVCaptureSession { session }
    private let sessionQueue = DispatchQueue(label: "natyarambha.mudra.camera.session", qos: .userInitiated)
    private let outputQueue = DispatchQueue(label: "natyarambha.mudra.camera.output", qos: .userInteractive)
    private let videoOutput = AVCaptureVideoDataOutput()
    private var isConfigured = false
    private var lastTimestampMs: Int = 0

    private let handlerLock = NSLock()
    private var frameHandler: FrameHandler?
    private var captureAngle: CGFloat?

    /// Updates the rotation angle applied to video frames sent to the detector.
    func setCaptureRotationAngle(_ angle: CGFloat) {
        handlerLock.lock()
        captureAngle = angle
        handlerLock.unlock()

        sessionQueue.async { [weak self] in
            guard let self,
                  let connection = self.videoOutput.connection(with: .video),
                  connection.isVideoRotationAngleSupported(angle),
                  connection.videoRotationAngle != angle else { return }
            connection.videoRotationAngle = angle
        }
    }

    /// Starts the session, asking for camera permission if needed.
    /// `completion` is called once with `false` when access is denied or no camera is available.
    func start(frameHandler: @escaping FrameHandler, completion: @escaping @Sendable (Bool) -> Void) {
        handlerLock.lock()
        self.frameHandler = frameHandler
        handlerLock.unlock()

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            startRunning(completion: completion)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                guard granted, let self else {
                    completion(false)
                    return
                }
                self.startRunning(completion: completion)
            }
        default:
            completion(false)
        }
    }

    func stop() {
        handlerLock.lock()
        frameHandler = nil
        handlerLock.unlock()

        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    private func startRunning(completion: @escaping @Sendable (Bool) -> Void) {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            guard self.configureIfNeeded() else {
                completion(false)
                return
            }
            if !self.session.isRunning {
                self.session.startRunning()
            }
            completion(true)
        }
    }

    private func configureIfNeeded() -> Bool {
        if isConfigured { return true }

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
                ?? AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device) else {
            return false
        }

        session.beginConfiguration()
        defer { session.commitConfiguration() }

        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        }
        guard session.canAddInput(input) else { return false }
        session.addInput(input)

        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)
        ]
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: outputQueue)
        guard session.canAddOutput(videoOutput) else { return false }
        session.addOutput(videoOutput)

        if let connection = videoOutput.connection(with: .video) {
            handlerLock.lock()
            let storedAngle = captureAngle
            handlerLock.unlock()
            let initialAngle = storedAngle
                ?? AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil)
                    .videoRotationAngleForHorizonLevelCapture
            if connection.isVideoRotationAngleSupported(initialAngle) {
                connection.videoRotationAngle = initialAngle
            }
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = (device.position == .front)
            }
        }

        isConfigured = true
        return true
    }
}

extension MudraCameraSession: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        handlerLock.lock()
        let handler = frameHandler
        handlerLock.unlock()
        guard let handler else { return }

        let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        let rawMs = Int(CMTimeGetSeconds(pts) * 1000.0)
        // MediaPipe's .video mode requires strictly increasing timestamps.
        let timestampMs = max(rawMs, lastTimestampMs + 1)
        lastTimestampMs = timestampMs
        handler(pixelBuffer, timestampMs)
    }
}
