//
//  CameraPreviewView.swift
//  Natyarambha
//
//  Live, mirrored camera preview for a capture session, filling its frame.
//  A rotation coordinator keeps the preview upright for the way the phone is
//  held, and reports the matching angle for recordings.
//

import SwiftUI
import AVFoundation
import UIKit

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    /// The camera feeding the session, for rotation tracking.
    var device: AVCaptureDevice?
    /// Receives the angle that keeps recorded video upright.
    var onCaptureAngle: ((CGFloat) -> Void)?

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.onCaptureAngle = onCaptureAngle
        view.attach(session, device: device)
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {
        view.onCaptureAngle = onCaptureAngle
        view.attach(session, device: device)
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        var onCaptureAngle: ((CGFloat) -> Void)?
        private var previewLayer: AVCaptureVideoPreviewLayer? { layer as? AVCaptureVideoPreviewLayer }
        private var coordinator: AVCaptureDevice.RotationCoordinator?
        private var observations: [NSKeyValueObservation] = []
        private weak var trackedDevice: AVCaptureDevice?
        private var startObserver: NSObjectProtocol?

        func attach(_ session: AVCaptureSession, device: AVCaptureDevice?) {
            guard let previewLayer else { return }
            previewLayer.videoGravity = .resizeAspectFill
            if previewLayer.session !== session {
                previewLayer.session = session
                if let startObserver { NotificationCenter.default.removeObserver(startObserver) }
                // The preview connection only exists once the session runs.
                startObserver = NotificationCenter.default.addObserver(
                    forName: AVCaptureSession.didStartRunningNotification, object: session, queue: .main
                ) { [weak self] _ in
                    MainActor.assumeIsolated {
                        guard let self, let coordinator = self.coordinator else { return }
                        self.applyPreview(coordinator.videoRotationAngleForHorizonLevelPreview)
                    }
                }
            }
            if let device, device !== trackedDevice { track(device) }
        }

        /// Observes the coordinator's angles. Both are read once first, since
        /// observation only reports later changes.
        private func track(_ device: AVCaptureDevice) {
            guard let previewLayer else { return }
            trackedDevice = device
            observations.forEach { $0.invalidate() }
            observations.removeAll()

            let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: previewLayer)
            self.coordinator = coordinator
            applyPreview(coordinator.videoRotationAngleForHorizonLevelPreview)
            onCaptureAngle?(coordinator.videoRotationAngleForHorizonLevelCapture)

            observations.append(coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: .new) { [weak self] _, change in
                guard let angle = change.newValue else { return }
                MainActor.assumeIsolated { self?.applyPreview(angle) }
            })
            observations.append(coordinator.observe(\.videoRotationAngleForHorizonLevelCapture, options: .new) { [weak self] _, change in
                guard let angle = change.newValue else { return }
                MainActor.assumeIsolated { self?.onCaptureAngle?(angle) }
            })
        }

        private func applyPreview(_ angle: CGFloat) {
            guard let connection = previewLayer?.connection else { return }
            if connection.isVideoRotationAngleSupported(angle) { connection.videoRotationAngle = angle }
        }

        deinit {
            observations.forEach { $0.invalidate() }
            if let startObserver { NotificationCenter.default.removeObserver(startObserver) }
        }
    }
}
