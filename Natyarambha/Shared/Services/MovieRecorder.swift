//
//  MovieRecorder.swift
//  Natyarambha
//
//  Front-camera video recorder with sound, for adavu practice. The recording
//  is mirrored like the preview, so learners see themselves as in a mirror.
//

import AVFoundation
import Foundation

nonisolated final class MovieRecorder: NSObject, AVCaptureFileOutputRecordingDelegate, @unchecked Sendable {
    enum StartResult: Sendable { case ready, denied, unavailable }

    private let session = AVCaptureSession()
    private let output = AVCaptureMovieFileOutput()
    private let queue = DispatchQueue(label: "natyarambha.adavu.recorder", qos: .userInitiated)
    private var isConfigured = false

    private let lock = NSLock()
    private var camera: AVCaptureDevice?
    /// Angle that makes the recording upright, from a rotation coordinator.
    private var captureAngle: CGFloat = 90
    private var finish: (@Sendable (URL?) -> Void)?
    private var started: (@Sendable () -> Void)?

    /// Shown by the preview layer.
    var captureSession: AVCaptureSession { session }

    /// The camera in use, once the session is configured.
    var device: AVCaptureDevice? {
        lock.lock(); defer { lock.unlock() }
        return camera
    }

    /// Stores the angle a rotation coordinator reports for capture; applied
    /// when the next take starts.
    func setCaptureRotationAngle(_ angle: CGFloat) {
        lock.lock()
        captureAngle = angle
        lock.unlock()
        queue.async {
            guard !self.output.isRecording, let connection = self.output.connection(with: .video),
                  connection.isVideoRotationAngleSupported(angle) else { return }
            connection.videoRotationAngle = angle
        }
    }

    static var isAuthorized: Bool {
        AVCaptureDevice.authorizationStatus(for: .video) == .authorized
    }

    /// Asks for camera (and microphone) access if needed, then starts the preview.
    func start() async -> StartResult {
        guard await Self.requestAccess(for: .video) else { return .denied }
        // Sound is optional: without the microphone the video still records.
        _ = await Self.requestAccess(for: .audio)
        return await withCheckedContinuation { continuation in
            queue.async {
                guard self.configureIfNeeded() else {
                    continuation.resume(returning: .unavailable)
                    return
                }
                if !self.session.isRunning { self.session.startRunning() }
                continuation.resume(returning: .ready)
            }
        }
    }

    func stop() {
        queue.async {
            if self.output.isRecording { self.output.stopRecording() }
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    /// Starts a take. `onStarted` fires once frames are actually being written,
    /// so anything played alongside (practice music) can start in sync.
    func startRecording(to url: URL, onStarted: (@Sendable () -> Void)? = nil) {
        queue.async {
            self.lock.lock()
            self.started = onStarted
            self.lock.unlock()
            guard self.session.isRunning, !self.output.isRecording else { return }
            if let connection = self.output.connection(with: .video) {
                if connection.isVideoMirroringSupported {
                    connection.automaticallyAdjustsVideoMirroring = false
                    connection.isVideoMirrored = true
                }
                self.lock.lock()
                let angle = self.captureAngle
                self.lock.unlock()
                if connection.isVideoRotationAngleSupported(angle) { connection.videoRotationAngle = angle }
            }
            self.output.startRecording(to: url, recordingDelegate: self)
        }
    }

    /// Stops the current take; returns its file, or nil if nothing was written.
    func stopRecording() async -> URL? {
        await withCheckedContinuation { continuation in
            queue.async {
                guard self.output.isRecording else {
                    continuation.resume(returning: nil)
                    return
                }
                self.lock.lock()
                self.finish = { continuation.resume(returning: $0) }
                self.lock.unlock()
                self.output.stopRecording()
            }
        }
    }

    // MARK: AVCaptureFileOutputRecordingDelegate

    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {
        lock.lock()
        let begin = started
        started = nil
        lock.unlock()
        begin?()
    }

    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection], error: Error?) {
        // An error can still leave a playable file (e.g. the maximum length was hit).
        let written = FileManager.default.fileExists(atPath: outputFileURL.path)
        lock.lock()
        let done = finish
        finish = nil
        lock.unlock()
        done?(written ? outputFileURL : nil)
    }

    // MARK: Setup

    private static func requestAccess(for type: AVMediaType) async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: type) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: type)
        default: return false
        }
    }

    private func configureIfNeeded() -> Bool {
        if isConfigured { return true }
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
                ?? AVCaptureDevice.default(for: .video),
              let cameraInput = try? AVCaptureDeviceInput(device: camera) else { return false }

        // Record and play at once, through the loudspeaker (not the earpiece),
        // so practice music can be heard while recording.
        session.automaticallyConfiguresApplicationAudioSession = false
        try? AVAudioSession.sharedInstance().setCategory(
            .playAndRecord, mode: .videoRecording,
            options: [.defaultToSpeaker, .allowBluetoothA2DP, .mixWithOthers]
        )
        try? AVAudioSession.sharedInstance().setActive(true)

        session.beginConfiguration()
        session.sessionPreset = .high
        guard session.canAddInput(cameraInput), session.canAddOutput(output) else {
            session.commitConfiguration()
            return false
        }
        session.addInput(cameraInput)
        lock.lock()
        self.camera = camera
        lock.unlock()
        if AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
           let mic = AVCaptureDevice.default(for: .audio),
           let micInput = try? AVCaptureDeviceInput(device: mic),
           session.canAddInput(micInput) {
            session.addInput(micInput)
        }
        session.addOutput(output)
        // Keep takes short and storage modest.
        output.maxRecordedDuration = CMTime(seconds: 300, preferredTimescale: 600)
        session.commitConfiguration()
        isConfigured = true
        return true
    }
}
