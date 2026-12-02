//
//  MudraLiveCameraViews.swift
//  Natyarambha
//
//  Live camera preview and MediaPipe hand skeleton for mudra practice,
//  ported from the Mudra-detection project.
//

import AVFoundation
import SwiftUI
import UIKit
import simd

// MARK: - Live Preview

/// Full-screen, aspect-fill preview of the practice camera session.
/// Uses `AVCaptureDevice.RotationCoordinator` so the preview and captured
/// frames stay upright across devices and orientations.
struct MudraCameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    var onCaptureAngle: ((CGFloat) -> Void)?

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.onCaptureAngle = onCaptureAngle
        view.attach(session)
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.onCaptureAngle = onCaptureAngle
        uiView.attach(session)
    }

    final class PreviewView: UIView {
        var onCaptureAngle: ((CGFloat) -> Void)?
        private var coordinator: AVCaptureDevice.RotationCoordinator?
        private var observations: [NSKeyValueObservation] = []
        private weak var trackedDevice: AVCaptureDevice?
        private var trackedHasWindow = false
        private var startObserver: NSObjectProtocol?

        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        private var previewLayer: AVCaptureVideoPreviewLayer {
            // `layerClass` guarantees the backing layer type.
            layer as! AVCaptureVideoPreviewLayer
        }

        deinit {
            observations.forEach { $0.invalidate() }
            if let startObserver {
                NotificationCenter.default.removeObserver(startObserver)
            }
        }

        func attach(_ session: AVCaptureSession) {
            previewLayer.videoGravity = .resizeAspectFill
            if previewLayer.session !== session {
                previewLayer.session = session

                if let startObserver {
                    NotificationCenter.default.removeObserver(startObserver)
                }
                // The input device and preview connection may not exist until the session finishes configuring and starts.
                startObserver = NotificationCenter.default.addObserver(
                    forName: AVCaptureSession.didStartRunningNotification,
                    object: session,
                    queue: .main
                ) { [weak self] _ in
                    MainActor.assumeIsolated { self?.refreshRotationTracking() }
                }
            }
            refreshRotationTracking()
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            refreshRotationTracking()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            if let coordinator {
                applyPreview(coordinator.videoRotationAngleForHorizonLevelPreview)
            }
        }

        private func refreshRotationTracking() {
            guard let session = previewLayer.session,
                  let device = (session.inputs.first { ($0 as? AVCaptureDeviceInput)?.device.hasMediaType(.video) == true } as? AVCaptureDeviceInput)?.device
                    ?? (session.inputs.first as? AVCaptureDeviceInput)?.device else {
                return
            }

            let hasWindow = (window != nil)
            // Recreate the coordinator once the layer joins a window so it can measure its interface orientation.
            if coordinator == nil || trackedDevice !== device || (!trackedHasWindow && hasWindow) {
                trackedDevice = device
                trackedHasWindow = hasWindow
                observations.forEach { $0.invalidate() }
                observations.removeAll()

                let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: previewLayer)
                self.coordinator = coordinator

                applyPreview(coordinator.videoRotationAngleForHorizonLevelPreview)
                onCaptureAngle?(coordinator.videoRotationAngleForHorizonLevelCapture)

                observations.append(
                    coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: .new) { [weak self] _, change in
                        guard let angle = change.newValue else { return }
                        MainActor.assumeIsolated { self?.applyPreview(angle) }
                    }
                )
                observations.append(
                    coordinator.observe(\.videoRotationAngleForHorizonLevelCapture, options: .new) { [weak self] _, change in
                        guard let angle = change.newValue else { return }
                        MainActor.assumeIsolated { self?.onCaptureAngle?(angle) }
                    }
                )
            } else if let coordinator {
                applyPreview(coordinator.videoRotationAngleForHorizonLevelPreview)
            }
        }

        private func applyPreview(_ angle: CGFloat) {
            guard let connection = previewLayer.connection,
                  connection.isVideoRotationAngleSupported(angle) else { return }
            if connection.videoRotationAngle != angle {
                connection.videoRotationAngle = angle
            }
        }
    }
}

// MARK: - Skeleton Overlay

/// Colour-coded joints and bones for each tracked hand, drawn over the preview.
/// Landmarks are mapped with the same aspect-fill crop the preview layer uses.
struct MudraSkeletonOverlay: View {
    let hands: [TrackedHand]
    /// Pixel size of the analysed frame (portrait).
    let frameSize: CGSize

    private enum Finger {
        case wrist, thumb, index, middle, ring, pinky

        var color: Color {
            switch self {
            case .wrist:  return Color(red: 1.00, green: 0.42, blue: 0.35)
            case .thumb:  return Color(red: 1.00, green: 0.72, blue: 0.22)
            case .index:  return Color(red: 0.00, green: 0.90, blue: 0.46)
            case .middle: return Color(red: 0.22, green: 0.74, blue: 0.98)
            case .ring:   return Color(red: 0.68, green: 0.48, blue: 1.00)
            case .pinky:  return Color(red: 1.00, green: 0.40, blue: 0.75)
            }
        }

        static func forLandmark(_ index: Int) -> Finger {
            switch index {
            case 0: return .wrist
            case 1...4: return .thumb
            case 5...8: return .index
            case 9...12: return .middle
            case 13...16: return .ring
            default: return .pinky
            }
        }
    }

    private static let bones: [(Int, Int, Finger)] = [
        (0, 1, .thumb), (0, 5, .index), (0, 9, .middle), (0, 13, .ring), (0, 17, .pinky),
        (5, 9, .wrist), (9, 13, .wrist), (13, 17, .wrist),
        (1, 2, .thumb), (2, 3, .thumb), (3, 4, .thumb),
        (5, 6, .index), (6, 7, .index), (7, 8, .index),
        (9, 10, .middle), (10, 11, .middle), (11, 12, .middle),
        (13, 14, .ring), (14, 15, .ring), (15, 16, .ring),
        (17, 18, .pinky), (18, 19, .pinky), (19, 20, .pinky)
    ]

    private static let fingertips: Set<Int> = [4, 8, 12, 16, 20]

    var body: some View {
        Canvas { context, size in
            let map = aspectFillMapping(into: size)

            for hand in hands where hand.landmarks.count == BiomechanicalExtractor.landmarkCount {
                for (a, b, finger) in Self.bones {
                    var path = Path()
                    path.move(to: map(hand.landmarks[a]))
                    path.addLine(to: map(hand.landmarks[b]))
                    context.stroke(
                        path,
                        with: .color(finger.color.opacity(0.85)),
                        style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round)
                    )
                }

                for (index, landmark) in hand.landmarks.enumerated() {
                    let point = map(landmark)
                    let radius: CGFloat = index == 0 ? 7 : (Self.fingertips.contains(index) ? 6 : 4.2)
                    let halo = CGRect(x: point.x - radius - 2, y: point.y - radius - 2, width: (radius + 2) * 2, height: (radius + 2) * 2)
                    let node = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: halo), with: .color(.black.opacity(0.35)))
                    context.fill(Path(ellipseIn: node), with: .color(Finger.forLandmark(index).color))
                    context.stroke(Path(ellipseIn: node), with: .color(.white.opacity(0.9)), lineWidth: 1.4)
                }

                // Handedness tag next to the wrist.
                let wrist = map(hand.landmarks[0])
                let badge = CGRect(x: wrist.x + 10, y: wrist.y - 10, width: 20, height: 20)
                context.fill(Path(ellipseIn: badge), with: .color(.black.opacity(0.65)))
                context.draw(
                    Text(hand.handedness == .left ? "L" : "R")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white),
                    at: CGPoint(x: badge.midX, y: badge.midY)
                )
            }
        }
        .allowsHitTesting(false)
    }

    /// Normalized landmark → view point, replicating `.resizeAspectFill` cropping.
    private func aspectFillMapping(into size: CGSize) -> (simd_float3) -> CGPoint {
        let source = frameSize.width > 0 && frameSize.height > 0 ? frameSize : CGSize(width: 720, height: 1280)
        let scale = max(size.width / source.width, size.height / source.height)
        let drawn = CGSize(width: source.width * scale, height: source.height * scale)
        let origin = CGPoint(x: (size.width - drawn.width) / 2, y: (size.height - drawn.height) / 2)
        return { landmark in
            CGPoint(
                x: origin.x + CGFloat(landmark.x) * drawn.width,
                y: origin.y + CGFloat(landmark.y) * drawn.height
            )
        }
    }
}
