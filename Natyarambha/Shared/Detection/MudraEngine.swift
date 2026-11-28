import Foundation
import CoreML
import simd

/// A single tracked hand with 21 3D normalized landmarks in MediaPipe image space.
nonisolated public struct TrackedHand: Identifiable, Sendable {
    public let id: UUID
    public let landmarks: [simd_float3]
    public let handedness: HandChirality
    public let confidence: Float
    public let timestamp: TimeInterval

    public init(
        id: UUID = UUID(),
        landmarks: [simd_float3],
        handedness: HandChirality,
        confidence: Float = 1.0,
        timestamp: TimeInterval = 0.0
    ) {
        self.id = id
        self.landmarks = landmarks
        self.handedness = handedness
        self.confidence = confidence
        self.timestamp = timestamp
    }
}

/// Real-time verification status for practice and free recognition modes.
nonisolated public enum MudraVerificationStatus: Equatable, Sendable {
    case noHandDetected
    case waitingForSecondHand
    case match(confidence: Float)
    case closeAttempt(confidence: Float)
    case incorrect(detectedMudraID: String?, confidence: Float)
}

/// Component breakdown for a single hand inside a Samyukta (double-hand) evaluation.
nonisolated public struct HandComponentStatus: Equatable, Sendable {
    public let expectedMudraID: String
    public let detectedMudraID: String
    public let confidence: Float
    public let isMatched: Bool
}

/// Complete verification / recognition output consumed by SwiftUI HUD.
nonisolated public struct MudraVerificationResult: Sendable {
    public let status: MudraVerificationStatus
    public let targetMudraID: String?
    public let predictedMudraID: String?
    public let targetScore: Float
    public let topConfidence: Float
    public let correctiveTips: [String]
    public let leftComponent: HandComponentStatus?
    public let rightComponent: HandComponentStatus?
    public let topCandidates: [(mudraID: String, score: Float)]

    public var displayScorePercentage: Int {
        Int((targetMudraID != nil ? targetScore : topConfidence) * 100.0)
    }
}

/// Core ML inference & permutation-invariant verification engine for Asamyukta (26) and Samyukta (21) mudras.
nonisolated public final class MudraEngine: @unchecked Sendable {
    public nonisolated static let asamyuktaMatchThreshold: Float = 0.35
    public nonisolated static let samyuktaMatchThreshold: Float = 0.45
    public nonisolated static let closeAttemptThreshold: Float = 0.25

    private let asamyuktaModel: MLModel?
    private let samyuktaModel: MLModel?
    private let taxonomy: MudraTaxonomy
    private let smootherLock = NSLock()
    private var smoothedScoreHistory: [String: Float] = [:]
    private let emaAlpha: Float = 0.45

    public init(
        taxonomy: MudraTaxonomy = .shared,
        bundle: Bundle = .main,
        asamyuktaModelName: String = "AsamyuktaClassifier",
        samyuktaModelName: String = "SamyuktaDualClassifier"
    ) {
        self.taxonomy = taxonomy
        self.asamyuktaModel = Self.loadModel(named: asamyuktaModelName, bundle: bundle)
            ?? Self.loadModel(named: "AsamyuktaClassifier", bundle: bundle)
        self.samyuktaModel = Self.loadModel(named: samyuktaModelName, bundle: bundle)
            ?? Self.loadModel(named: "SamyuktaDualClassifier", bundle: bundle)
    }

    public var isReady: Bool {
        asamyuktaModel != nil && samyuktaModel != nil
    }

    // MARK: - Core ML Loading & Inference

    private static func loadModel(named name: String, bundle: Bundle) -> MLModel? {
        let config = MLModelConfiguration()
        config.computeUnits = .all

        if let compiledURL = bundle.url(forResource: name, withExtension: "mlmodelc") {
            return try? MLModel(contentsOf: compiledURL, configuration: config)
        }
        if let rawURL = bundle.url(forResource: name, withExtension: "mlmodel"),
           let compiledURL = try? MLModel.compileModel(at: rawURL) {
            return try? MLModel(contentsOf: compiledURL, configuration: config)
        }
        return nil
    }

    private func predictProbabilities(model: MLModel?, features: [Float]) -> [String: Float] {
        guard let model else { return [:] }
        do {
            let array = try MLMultiArray(shape: [NSNumber(value: features.count)], dataType: .double)
            let ptr = array.dataPointer.assumingMemoryBound(to: Double.self)
            for i in 0..<features.count {
                ptr[i] = Double(features[i])
            }
            let provider = try MLDictionaryFeatureProvider(dictionary: ["features": MLFeatureValue(multiArray: array)])
            let output = try model.prediction(from: provider)
            if let probs = output.featureValue(for: "classLabel_probs")?.dictionaryValue as? [String: NSNumber] {
                var result: [String: Float] = [:]
                result.reserveCapacity(probs.count)
                for (k, v) in probs {
                    result[k] = v.floatValue
                }
                return result
            }
            if let label = output.featureValue(for: "classLabel")?.stringValue {
                return [label: 1.0]
            }
        } catch {
            print("[MudraEngine] Core ML prediction error: \(error)")
        }
        return [:]
    }

    public func resetSmoothing() {
        smootherLock.lock()
        smoothedScoreHistory.removeAll()
        smootherLock.unlock()
    }

    private func smoothProbabilities(_ raw: [String: Float], keyPrefix: String) -> [String: Float] {
        smootherLock.lock()
        defer { smootherLock.unlock() }
        var smoothed: [String: Float] = [:]
        for (label, value) in raw {
            let key = "\(keyPrefix):\(label)"
            let prev = smoothedScoreHistory[key] ?? value
            let next = emaAlpha * value + (1.0 - emaAlpha) * prev
            smoothedScoreHistory[key] = next
            smoothed[label] = next
        }
        return smoothed
    }

    // MARK: - Target Verification Mode

    /// Verifies live tracked hands against a target mudra (Asamyukta or Samyukta).
    public func verify(hands: [TrackedHand], targetMudraID: String) -> MudraVerificationResult {
        let canonicalTarget = MudraTaxonomy.taxonomyID(for: targetMudraID)
        let modelTarget = MudraTaxonomy.modelLabel(for: canonicalTarget)
        let isSamyukta = taxonomy.isSamyukta(canonicalTarget)

        guard !hands.isEmpty else {
            resetSmoothing()
            return MudraVerificationResult(
                status: .noHandDetected,
                targetMudraID: canonicalTarget,
                predictedMudraID: nil,
                targetScore: 0.0,
                topConfidence: 0.0,
                correctiveTips: ["Hold your hand clearly inside the camera frame."],
                leftComponent: nil,
                rightComponent: nil,
                topCandidates: []
            )
        }

        if isSamyukta {
            return verifySamyukta(hands: hands, canonicalTarget: canonicalTarget, modelTarget: modelTarget)
        } else {
            return verifyAsamyukta(hands: hands, canonicalTarget: canonicalTarget, modelTarget: modelTarget)
        }
    }

    private func verifyAsamyukta(
        hands: [TrackedHand],
        canonicalTarget: String,
        modelTarget: String
    ) -> MudraVerificationResult {
        let primaryHand = hands.first(where: { $0.handedness == .right }) ?? hands[0]
        let features112 = BiomechanicalExtractor.extract112(
            landmarks: primaryHand.landmarks,
            handedness: primaryHand.handedness
        )
        let rawProbs = predictProbabilities(model: asamyuktaModel, features: features112)
        let probs = smoothProbabilities(rawProbs, keyPrefix: "asam")

        let targetScore = probs[modelTarget] ?? 0.0
        let sorted = probs.sorted { $0.value > $1.value }
        let topPair = sorted.first
        let topID = topPair.map { MudraTaxonomy.taxonomyID(for: $0.key) }
        let topConf = topPair?.value ?? 0.0

        let status: MudraVerificationStatus
        if targetScore >= Self.asamyuktaMatchThreshold {
            status = .match(confidence: targetScore)
        } else if targetScore >= Self.closeAttemptThreshold {
            status = .closeAttempt(confidence: targetScore)
        } else {
            status = .incorrect(detectedMudraID: topID, confidence: targetScore)
        }

        let tips = generateAsamyuktaTips(
            targetID: canonicalTarget,
            targetScore: targetScore,
            topID: topID,
            features112: features112
        )

        return MudraVerificationResult(
            status: status,
            targetMudraID: canonicalTarget,
            predictedMudraID: topID,
            targetScore: targetScore,
            topConfidence: topConf,
            correctiveTips: tips,
            leftComponent: nil,
            rightComponent: nil,
            topCandidates: sorted.prefix(3).map { (MudraTaxonomy.taxonomyID(for: $0.key), $0.value) }
        )
    }

    private func verifySamyukta(
        hands: [TrackedHand],
        canonicalTarget: String,
        modelTarget: String
    ) -> MudraVerificationResult {
        guard hands.count >= 2 else {
            return MudraVerificationResult(
                status: .waitingForSecondHand,
                targetMudraID: canonicalTarget,
                predictedMudraID: nil,
                targetScore: 0.0,
                topConfidence: 0.0,
                correctiveTips: ["Hold both hands in camera frame"],
                leftComponent: nil,
                rightComponent: nil,
                topCandidates: []
            )
        }

        let h0 = hands[0]
        let h1 = hands[1]

        // Permutation Invariance: evaluate both (H0, H1) and (H1, H0)
        let featuresH0H1 = BiomechanicalExtractor.extract248(left: h0.landmarks, right: h1.landmarks)
        let featuresH1H0 = BiomechanicalExtractor.extract248(left: h1.landmarks, right: h0.landmarks)

        let probsForward = predictProbabilities(model: samyuktaModel, features: featuresH0H1)
        let probsSwapped = predictProbabilities(model: samyuktaModel, features: featuresH1H0)

        let scoreForward = probsForward[modelTarget] ?? 0.0
        let scoreSwapped = probsSwapped[modelTarget] ?? 0.0

        let useForward = scoreForward >= scoreSwapped
        let bestProbs = smoothProbabilities(useForward ? probsForward : probsSwapped, keyPrefix: "samy")
        let bestOrderedLeft = useForward ? h0 : h1
        let bestOrderedRight = useForward ? h1 : h0
        let bestDualFeatures = useForward ? featuresH0H1 : featuresH1H0

        let targetScore = max(scoreForward, scoreSwapped)
        let smoothedTargetScore = max(targetScore, bestProbs[modelTarget] ?? targetScore)

        let sorted = bestProbs.sorted { $0.value > $1.value }
        let topID = sorted.first.map { MudraTaxonomy.taxonomyID(for: $0.key) }
        let topConf = sorted.first?.value ?? 0.0

        // Component check against `samyukta_components` in mudra_taxonomy.json
        let (leftComp, rightComp) = evaluateSamyuktaComponents(
            leftHand: bestOrderedLeft,
            rightHand: bestOrderedRight,
            targetID: canonicalTarget
        )

        let status: MudraVerificationStatus
        if smoothedTargetScore >= Self.samyuktaMatchThreshold {
            status = .match(confidence: smoothedTargetScore)
        } else if smoothedTargetScore >= Self.closeAttemptThreshold {
            status = .closeAttempt(confidence: smoothedTargetScore)
        } else {
            status = .incorrect(detectedMudraID: topID, confidence: smoothedTargetScore)
        }

        let tips = generateSamyuktaTips(
            targetID: canonicalTarget,
            score: smoothedTargetScore,
            topID: topID,
            leftComp: leftComp,
            rightComp: rightComp,
            dualFeatures: bestDualFeatures
        )

        return MudraVerificationResult(
            status: status,
            targetMudraID: canonicalTarget,
            predictedMudraID: topID,
            targetScore: smoothedTargetScore,
            topConfidence: topConf,
            correctiveTips: tips,
            leftComponent: leftComp,
            rightComponent: rightComp,
            topCandidates: sorted.prefix(3).map { (MudraTaxonomy.taxonomyID(for: $0.key), $0.value) }
        )
    }

    // MARK: - Free Recognition Mode

    /// Classifies any detected single or dual-hand gesture without a fixed target.
    public func recognizeFree(hands: [TrackedHand]) -> MudraVerificationResult {
        guard !hands.isEmpty else {
            resetSmoothing()
            return MudraVerificationResult(
                status: .noHandDetected,
                targetMudraID: nil,
                predictedMudraID: nil,
                targetScore: 0.0,
                topConfidence: 0.0,
                correctiveTips: ["Hold one hand (Asamyukta) or both hands (Samyukta) in frame."],
                leftComponent: nil,
                rightComponent: nil,
                topCandidates: []
            )
        }

        if hands.count >= 2 {
            // Order left/right consistently by X coordinate when needed, and evaluate permutation-invariantly
            let (hL, hR) = orderedPair(hands[0], hands[1])
            let fForward = BiomechanicalExtractor.extract248(left: hL.landmarks, right: hR.landmarks)
            let fSwapped = BiomechanicalExtractor.extract248(left: hR.landmarks, right: hL.landmarks)
            let pForward = predictProbabilities(model: samyuktaModel, features: fForward)
            let pSwapped = predictProbabilities(model: samyuktaModel, features: fSwapped)

            let maxForward = pForward.values.max() ?? 0.0
            let maxSwapped = pSwapped.values.max() ?? 0.0
            let bestProbs = smoothProbabilities(maxForward >= maxSwapped ? pForward : pSwapped, keyPrefix: "free_samy")
            let sorted = bestProbs.sorted { $0.value > $1.value }
            let topID = sorted.first.map { MudraTaxonomy.taxonomyID(for: $0.key) }
            let topConf = sorted.first?.value ?? 0.0

            let status: MudraVerificationStatus
            if topConf >= Self.samyuktaMatchThreshold {
                status = .match(confidence: topConf)
            } else if topConf >= Self.closeAttemptThreshold {
                status = .closeAttempt(confidence: topConf)
            } else {
                status = .incorrect(detectedMudraID: topID, confidence: topConf)
            }

            let tip = topID.map { "\(MudraTaxonomy.displayName(for: $0)) detected (\(Int(topConf * 100))%)" }
                ?? "Hold pose steady for Samyukta recognition."

            return MudraVerificationResult(
                status: status,
                targetMudraID: nil,
                predictedMudraID: topID,
                targetScore: topConf,
                topConfidence: topConf,
                correctiveTips: [tip],
                leftComponent: nil,
                rightComponent: nil,
                topCandidates: sorted.prefix(3).map { (MudraTaxonomy.taxonomyID(for: $0.key), $0.value) }
            )
        } else {
            let hand = hands[0]
            let f112 = BiomechanicalExtractor.extract112(landmarks: hand.landmarks, handedness: hand.handedness)
            let probs = smoothProbabilities(predictProbabilities(model: asamyuktaModel, features: f112), keyPrefix: "free_asam")
            let sorted = probs.sorted { $0.value > $1.value }
            let topID = sorted.first.map { MudraTaxonomy.taxonomyID(for: $0.key) }
            let topConf = sorted.first?.value ?? 0.0

            let status: MudraVerificationStatus
            if topConf >= Self.asamyuktaMatchThreshold {
                status = .match(confidence: topConf)
            } else if topConf >= Self.closeAttemptThreshold {
                status = .closeAttempt(confidence: topConf)
            } else {
                status = .incorrect(detectedMudraID: topID, confidence: topConf)
            }

            let tip = topID.map { "\(MudraTaxonomy.displayName(for: $0)) detected (\(Int(topConf * 100))%)" }
                ?? "Hold pose steady for Asamyukta recognition."

            return MudraVerificationResult(
                status: status,
                targetMudraID: nil,
                predictedMudraID: topID,
                targetScore: topConf,
                topConfidence: topConf,
                correctiveTips: [tip],
                leftComponent: nil,
                rightComponent: nil,
                topCandidates: sorted.prefix(3).map { (MudraTaxonomy.taxonomyID(for: $0.key), $0.value) }
            )
        }
    }

    // MARK: - Samyukta Component Verification & Corrective Feedback

    private func evaluateSamyuktaComponents(
        leftHand: TrackedHand,
        rightHand: TrackedHand,
        targetID: String
    ) -> (HandComponentStatus, HandComponentStatus) {
        let rule = taxonomy.componentRule(for: targetID)
        let expectedLeft = rule?.primaryLeft ?? "pataka"
        let expectedRight = rule?.primaryRight ?? "pataka"
        let leftAllowed = rule?.leftAllowed ?? [expectedLeft]
        let rightAllowed = rule?.rightAllowed ?? [expectedRight]

        let fLeft = BiomechanicalExtractor.extract112(landmarks: leftHand.landmarks, handedness: .left)
        let fRight = BiomechanicalExtractor.extract112(landmarks: rightHand.landmarks, handedness: .right)

        let probsL = predictProbabilities(model: asamyuktaModel, features: fLeft)
        let probsR = predictProbabilities(model: asamyuktaModel, features: fRight)

        let topL = probsL.max { $0.value < $1.value }
        let topR = probsR.max { $0.value < $1.value }
        let topLID = MudraTaxonomy.taxonomyID(for: topL?.key ?? expectedLeft)
        let topRID = MudraTaxonomy.taxonomyID(for: topR?.key ?? expectedRight)

        var scoreL = leftAllowed.compactMap { probsL[MudraTaxonomy.modelLabel(for: $0)] }.max() ?? 0.0
        var scoreR = rightAllowed.compactMap { probsR[MudraTaxonomy.modelLabel(for: $0)] }.max() ?? 0.0

        if rule?.symmetric == true {
            let revL = rightAllowed.compactMap { probsL[MudraTaxonomy.modelLabel(for: $0)] }.max() ?? 0.0
            let revR = leftAllowed.compactMap { probsR[MudraTaxonomy.modelLabel(for: $0)] }.max() ?? 0.0
            if (revL + revR) > (scoreL + scoreR) {
                scoreL = revL
                scoreR = revR
            }
        }

        let leftMatched = scoreL >= 0.20 || (leftAllowed.contains(topLID) && (topL?.value ?? 0.0) >= 0.18)
        let rightMatched = scoreR >= 0.20 || (rightAllowed.contains(topRID) && (topR?.value ?? 0.0) >= 0.18)

        return (
            HandComponentStatus(
                expectedMudraID: expectedLeft,
                detectedMudraID: topLID,
                confidence: leftMatched ? scoreL : (topL?.value ?? 0.0),
                isMatched: leftMatched
            ),
            HandComponentStatus(
                expectedMudraID: expectedRight,
                detectedMudraID: topRID,
                confidence: rightMatched ? scoreR : (topR?.value ?? 0.0),
                isMatched: rightMatched
            )
        )
    }

    private func orderedPair(_ h0: TrackedHand, _ h1: TrackedHand) -> (TrackedHand, TrackedHand) {
        if h0.handedness == .left && h1.handedness == .right { return (h0, h1) }
        if h0.handedness == .right && h1.handedness == .left { return (h1, h0) }
        return h0.landmarks[0].x <= h1.landmarks[0].x ? (h0, h1) : (h1, h0)
    }

    private func generateAsamyuktaTips(
        targetID: String,
        targetScore: Float,
        topID: String?,
        features112: [Float]
    ) -> [String] {
        if targetScore >= Self.asamyuktaMatchThreshold {
            return targetScore >= 0.70
                ? ["Excellent \(MudraTaxonomy.displayName(for: targetID))! Clean finger alignment."]
                : ["Matched \(MudraTaxonomy.displayName(for: targetID)). Hold steady to refine crispness."]
        }

        var tips: [String] = []
        // Curl ratio indices in 112d vector: 35 (thumb), 36 (index), 37 (middle), 38 (ring), 39 (pinky)
        let indexCurl = features112[36]
        let ringCurl = features112[38]
        let thumbIndexDist = features112[15] // pairwise tip (4, 8)

        if targetID == "suchi" && indexCurl < 0.80 {
            tips.append("Straighten index finger")
        } else if targetID == "pataka" && (indexCurl < 0.85 || ringCurl < 0.85) {
            tips.append("Straighten all four fingers together")
        } else if targetID == "tripataka" && ringCurl > 0.82 {
            tips.append("Bend ring finger downward")
        } else if targetID == "hamsasya" && thumbIndexDist > 0.35 {
            tips.append("Touch thumb tip and index fingertip")
        } else if let topID, topID != targetID {
            tips.append("Resembles \(MudraTaxonomy.displayName(for: topID)) — adjust finger posture")
        } else {
            let desc = taxonomy.entry(for: targetID).description
            tips.append(desc.isEmpty ? "Adjust finger alignment for \(MudraTaxonomy.displayName(for: targetID))" : desc)
        }
        return tips
    }

    private func generateSamyuktaTips(
        targetID: String,
        score: Float,
        topID: String?,
        leftComp: HandComponentStatus,
        rightComp: HandComponentStatus,
        dualFeatures: [Float]
    ) -> [String] {
        if score >= Self.samyuktaMatchThreshold {
            return ["Great \(MudraTaxonomy.displayName(for: targetID))! Both hands aligned."]
        }

        // In 248d vector: 224..227 is wrist disp+dist; 227 = wrist normalized distance
        let wristDist = dualFeatures[227]
        let palmDist = dualFeatures[231]

        if ["swastikam", "katakavardhana", "kartariswastika", "garuda", "nagabandha", "berunda"].contains(targetID),
           wristDist > 0.85 {
            return ["Join wrists closer and cross forearms"]
        }
        if ["anjali", "kapotham", "samputa", "matsya", "chakra"].contains(targetID),
           palmDist > 0.90 {
            return ["Bring palms closer together"]
        }

        if leftComp.isMatched && !rightComp.isMatched {
            return ["Adjust right hand to form \(MudraTaxonomy.displayName(for: rightComp.expectedMudraID))"]
        }
        if rightComp.isMatched && !leftComp.isMatched {
            return ["Adjust left hand to form \(MudraTaxonomy.displayName(for: leftComp.expectedMudraID))"]
        }
        if let topID, topID != targetID {
            return ["Looks like \(MudraTaxonomy.displayName(for: topID)) — refine hand coupling"]
        }
        return ["Form \(MudraTaxonomy.displayName(for: leftComp.expectedMudraID)) & \(MudraTaxonomy.displayName(for: rightComp.expectedMudraID))"]
    }
}
