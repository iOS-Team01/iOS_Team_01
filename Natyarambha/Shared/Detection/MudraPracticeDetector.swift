//
//  MudraPracticeDetector.swift
//  Natyarambha
//

import AVFoundation
import CoreGraphics
import CoreVideo
import Foundation

/// One live-detection result for the mudra currently being practiced.
nonisolated struct MudraDetectionUpdate: Sendable {
    /// Mirrors the detection project's HUD states.
    enum Status: Sendable, Equatable {
        case scanning
        case needSecondHand
        case closeAttempt
        case adjustPose
        case match
    }

    /// Taxonomy ID of the target mudra that produced this update.
    let targetID: String
    /// 0...100. Reaches 90+ once the model considers the target mudra matched.
    let accuracy: Double
    let isMatch: Bool
    let status: Status
    /// Tracked hands in normalized, mirrored image coordinates (for the skeleton overlay).
    let hands: [TrackedHand]
    /// Pixel size of the analysed frame, used to map landmarks onto the preview.
    let frameSize: CGSize
    /// Corrective feedback from the engine; `nil` when no hand is visible.
    let tip: String?
    /// Taxonomy ID of the mudra the model currently sees, if any.
    let detectedMudraID: String?
    /// Per-hand checks for Samyukta (double-hand) targets.
    let leftComponent: HandComponentStatus?
    let rightComponent: HandComponentStatus?

    var handCount: Int { hands.count }

    static func scanning(frameSize: CGSize, targetID: String = "") -> MudraDetectionUpdate {
        MudraDetectionUpdate(
            targetID: targetID,
            accuracy: 0, isMatch: false, status: .scanning, hands: [], frameSize: frameSize,
            tip: nil, detectedMudraID: nil, leftComponent: nil, rightComponent: nil
        )
    }
}

/// Runs the camera → MediaPipe landmarks → Core ML mudra verification pipeline for practice mode.
nonisolated final class MudraPracticeDetector: @unchecked Sendable {
    private let camera = MudraCameraSession()
    private let lock = NSLock()

    private var pipeline: (landmarks: HandLandmarkService, engine: MudraEngine)?
    private var targetID: String?
    private var isSamyukta = false
    private var onUpdate: (@Sendable (MudraDetectionUpdate) -> Void)?

    /// Session backing the live preview on the practice screen.
    var captureSession: AVCaptureSession { camera.captureSession }

    /// Keeps analysed frames upright relative to gravity as device orientation changes.
    func setCaptureRotationAngle(_ angle: CGFloat) {
        camera.setCaptureRotationAngle(angle)
    }

    // MARK: - Mudra name mapping

    /// App mudra names that differ from the model's taxonomy IDs.
    private static let aliases: [String: String] = [
        "kapota": "kapotham",
        "karkata": "karkatta",
        "svastika": "swastikam",
        "kartarisvastika": "kartariswastika",
        "shakata": "sakata",
        "shankha": "shanka",
        "bherunda": "berunda"
    ]

    /// Maps an app mudra name (e.g. "Kartari-svastika") to a taxonomy ID, or `nil` when the
    /// trained models do not cover that mudra (e.g. Sandamsha, Dola, Utsanga).
    static func taxonomyID(forMudraNamed name: String) -> String? {
        let key = name.lowercased().filter { $0.isLetter }
        let id = aliases[key] ?? key
        let modelLabel = MudraTaxonomy.modelLabel(for: id)
        guard MudraTaxonomy.supportedAsamyuktaModelClasses.contains(modelLabel)
                || MudraTaxonomy.supportedSamyuktaModelClasses.contains(modelLabel) else {
            return nil
        }
        return MudraTaxonomy.taxonomyID(for: id)
    }

    // MARK: - Lifecycle

    /// Starts detection for `targetID`. `onUpdate` is called on a background queue for each processed
    /// frame; `onUnavailable` is called once if the camera can't be used (permission denied, no camera).
    func start(
        targetID: String,
        onUpdate: @escaping @Sendable (MudraDetectionUpdate) -> Void,
        onUnavailable: @escaping @Sendable () -> Void
    ) {
        setTarget(targetID)
        lock.lock()
        self.onUpdate = onUpdate
        lock.unlock()

        camera.start(
            frameHandler: { [weak self] pixelBuffer, timestampMs in
                self?.process(pixelBuffer, timestampMs: timestampMs)
            },
            completion: { started in
                if !started { onUnavailable() }
            }
        )
    }

    /// Switches the mudra being verified without restarting the camera.
    func setTarget(_ targetID: String) {
        lock.lock()
        self.targetID = targetID
        self.isSamyukta = MudraTaxonomy.shared.isSamyukta(targetID)
        let engine = pipeline?.engine
        lock.unlock()
        engine?.resetSmoothing()
    }

    func stop() {
        camera.stop()
        lock.lock()
        onUpdate = nil
        let engine = pipeline?.engine
        lock.unlock()
        engine?.resetSmoothing()
    }

    // MARK: - Frame processing

    private func process(_ pixelBuffer: CVPixelBuffer, timestampMs: Int) {
        lock.lock()
        let target = targetID
        let samyukta = isSamyukta
        let handler = onUpdate
        lock.unlock()
        guard let target, let handler else { return }

        let frameSize = CGSize(width: CVPixelBufferGetWidth(pixelBuffer), height: CVPixelBufferGetHeight(pixelBuffer))

        // Models are loaded on the first frame so starting practice never blocks the main thread.
        let (landmarks, engine) = loadedPipeline()
        guard landmarks.isReady, engine.isReady else {
            handler(.scanning(frameSize: frameSize, targetID: target))
            return
        }

        let hands = landmarks.detectHands(in: pixelBuffer, timestampMs: timestampMs, isSamyuktaTarget: samyukta)
        let result = engine.verify(hands: hands, targetMudraID: target)
        handler(Self.makeUpdate(from: result, targetID: target, hands: hands, frameSize: frameSize, isSamyukta: samyukta))
    }

    private func loadedPipeline() -> (landmarks: HandLandmarkService, engine: MudraEngine) {
        lock.lock()
        defer { lock.unlock() }
        if let pipeline { return pipeline }
        let built = (landmarks: HandLandmarkService(), engine: MudraEngine())
        pipeline = built
        return built
    }

    private static func makeUpdate(
        from result: MudraVerificationResult,
        targetID: String,
        hands: [TrackedHand],
        frameSize: CGSize,
        isSamyukta: Bool
    ) -> MudraDetectionUpdate {
        guard !hands.isEmpty else { return .scanning(frameSize: frameSize, targetID: targetID) }

        let threshold = isSamyukta ? MudraEngine.samyuktaMatchThreshold : MudraEngine.asamyuktaMatchThreshold
        let score = max(0, min(1, result.targetScore))
        let isMatch: Bool
        if case .match = result.status { isMatch = true } else { isMatch = false }

        // Below the match threshold the gauge climbs towards 90%; a match lands in 90...100%.
        let accuracy: Double
        if isMatch {
            accuracy = 90 + Double((score - threshold) / (1 - threshold)) * 10
        } else {
            accuracy = Double(score / threshold) * 90
        }

        let status: MudraDetectionUpdate.Status
        switch result.status {
        case .noHandDetected: status = .scanning
        case .waitingForSecondHand: status = .needSecondHand
        case .match: status = .match
        case .closeAttempt: status = .closeAttempt
        case .incorrect: status = .adjustPose
        }

        return MudraDetectionUpdate(
            targetID: targetID,
            accuracy: max(0, min(100, accuracy)),
            isMatch: isMatch,
            status: status,
            hands: hands,
            frameSize: frameSize,
            tip: result.correctiveTips.first,
            detectedMudraID: result.predictedMudraID,
            leftComponent: result.leftComponent,
            rightComponent: result.rightComponent
        )
    }
}
