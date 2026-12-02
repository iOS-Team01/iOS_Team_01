import Foundation
import Accelerate
import simd

/// Hand chirality matching MediaPipe HandLandmarker output.
nonisolated public enum HandChirality: String, Codable, Sendable {
    case left = "Left"
    case right = "Right"

    public init(label: String) {
        if label.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "left" {
            self = .left
        } else {
            self = .right
        }
    }
}

/// Deterministic biomechanical feature extractor implemented with Apple `Accelerate` and `simd`.
/// Matches `normalizer.py`, `feature_extractor.py`, and `samyukta_feature_extractor.py` bit-for-bit.
nonisolated public enum BiomechanicalExtractor: Sendable {
    public nonisolated static let landmarkCount = 21
    public nonisolated static let singleHandFeatureCount = 112
    public nonisolated static let dualHandFeatureCount = 248

    private nonisolated static let fingertipIndices = [4, 8, 12, 16, 20]

    private nonisolated static let fingerJointTriplets: [(Int, Int, Int)] = [
        // Thumb
        (0, 1, 2), (1, 2, 3), (2, 3, 4),
        // Index
        (0, 5, 6), (5, 6, 7), (6, 7, 8),
        // Middle
        (0, 9, 10), (9, 10, 11), (10, 11, 12),
        // Ring
        (0, 13, 14), (13, 14, 15), (14, 15, 16),
        // Pinky
        (0, 17, 18), (17, 18, 19), (18, 19, 20)
    ]

    private nonisolated static let curlChains: [[Int]] = [
        [2, 3, 4],       // Thumb: MCP -> IP -> TIP
        [5, 6, 7, 8],    // Index
        [9, 10, 11, 12], // Middle
        [13, 14, 15, 16],// Ring
        [17, 18, 19, 20] // Pinky
    ]

    private nonisolated static let crossFingertipPairs: [(Int, Int)] = [
        (4, 4),   // Thumb - Thumb
        (8, 8),   // Index - Index
        (12, 12), // Middle - Middle
        (16, 16), // Ring - Ring
        (20, 20), // Pinky - Pinky
        (4, 8),   // Left Thumb - Right Index
        (8, 4)    // Left Index - Right Thumb
    ]

    // MARK: - Hand Normalization

    /// Centers landmarks at wrist (0), scales by palm size (wrist -> middle MCP, fallback index MCP -> pinky MCP),
    /// and canonicalizes Left hands by negating X to match Right-hand coordinate frame.
    public nonisolated static func normalize(
        landmarks: [simd_float3],
        handedness: HandChirality
    ) -> (normalized: [simd_float3], scale: Float) {
        precondition(landmarks.count == landmarkCount, "Expected 21 landmarks")

        // Use Double internally for translation/scale stability, matching normalizer.py (float64 -> float32).
        let wrist = simd_double3(Double(landmarks[0].x), Double(landmarks[0].y), Double(landmarks[0].z))
        var centered = [simd_double3](repeating: .zero, count: landmarkCount)
        for i in 0..<landmarkCount {
            let p = simd_double3(Double(landmarks[i].x), Double(landmarks[i].y), Double(landmarks[i].z))
            centered[i] = p - wrist
        }

        let palmLength = simd_length(centered[9])
        let palmBreadth = simd_length(centered[5] - centered[17])
        var scale = palmLength > 1e-4 ? palmLength : palmBreadth
        if scale < 1e-4 {
            scale = 1.0
        }

        // Vectorized scaling across flattened 63-float buffer via Accelerate (vDSP_vsdivD).
        var flat = [Double](repeating: 0.0, count: landmarkCount * 3)
        for i in 0..<landmarkCount {
            let base = i * 3
            flat[base] = centered[i].x
            flat[base + 1] = centered[i].y
            flat[base + 2] = centered[i].z
        }
        var scaledFlat = [Double](repeating: 0.0, count: landmarkCount * 3)
        var divisor = scale
        vDSP_vsdivD(flat, 1, &divisor, &scaledFlat, 1, vDSP_Length(landmarkCount * 3))

        let flipX: Float = (handedness == .left) ? -1.0 : 1.0
        var normalized = [simd_float3]()
        normalized.reserveCapacity(landmarkCount)
        for i in 0..<landmarkCount {
            let base = i * 3
            let x = Float(scaledFlat[base]) * flipX
            let y = Float(scaledFlat[base + 1])
            let z = Float(scaledFlat[base + 2])
            normalized.append(simd_float3(x, y, z))
        }

        return (normalized, Float(scale))
    }

    // MARK: - 112-Dim Single-Hand Feature Extraction

    /// Extracts 112 biomechanical features from raw 21x3 landmarks and handedness.
    public nonisolated static func extract112(
        landmarks: [simd_float3],
        handedness: HandChirality = .right
    ) -> [Float] {
        let (norm, _) = normalize(landmarks: landmarks, handedness: handedness)
        return extract112(fromNormalized: norm)
    }

    /// Extracts 112 biomechanical features from already-normalized canonical landmarks.
    public nonisolated static func extract112(fromNormalized pts: [simd_float3]) -> [Float] {
        precondition(pts.count == landmarkCount, "Expected 21 normalized landmarks")

        var features = [Float]()
        features.reserveCapacity(singleHandFeatureCount)

        // 1. Joint Angles (15 dims)
        for (a, b, c) in fingerJointTriplets {
            features.append(computeAngle3D(pts[a], pts[b], pts[c]))
        }

        // 2. Pairwise Fingertip Distances (10 dims)
        for i in 0..<fingertipIndices.count {
            for j in (i + 1)..<fingertipIndices.count {
                features.append(simd_distance(pts[fingertipIndices[i]], pts[fingertipIndices[j]]))
            }
        }

        // 3. Fingertip-to-Palm Distances: 5 to wrist + 5 to middle MCP, interleaved (10 dims)
        let wrist = pts[0]
        let palmCenter = pts[9]
        for tipIdx in fingertipIndices {
            let tip = pts[tipIdx]
            features.append(simd_distance(tip, wrist))
            features.append(simd_distance(tip, palmCenter))
        }

        // 4. Finger Curl Ratios (5 dims)
        for chain in curlChains {
            let chord = simd_distance(pts[chain[chain.count - 1]], pts[chain[0]])
            var arc: Float = 0.0
            for k in 0..<(chain.count - 1) {
                arc += simd_distance(pts[chain[k + 1]], pts[chain[k]])
            }
            features.append(arc > 1e-6 ? (chord / arc) : 1.0)
        }

        // 5. Thumb-Finger Contact Distances (5 dims)
        let thumbTip = pts[4]
        let contactTargets = [8, 12, 16, 20, 6]
        for idx in contactTargets {
            features.append(simd_distance(thumbTip, pts[idx]))
        }

        // 6. Inter-Finger Spread Angles around Wrist (4 dims)
        features.append(computeAngle3D(pts[4], wrist, pts[8]))
        features.append(computeAngle3D(pts[8], wrist, pts[12]))
        features.append(computeAngle3D(pts[12], wrist, pts[16]))
        features.append(computeAngle3D(pts[16], wrist, pts[20]))

        // 7. Flattened Normalized 3D Coordinates (63 dims)
        for p in pts {
            features.append(p.x)
            features.append(p.y)
            features.append(p.z)
        }

        return features
    }

    // MARK: - 248-Dim Double-Hand Feature Extraction

    /// Extracts 248 features: 112 (Left) + 112 (Right) + 24 (Inter-hand coupling).
    public nonisolated static func extract248(
        left rawLeft: [simd_float3],
        right rawRight: [simd_float3]
    ) -> [Float] {
        precondition(rawLeft.count == landmarkCount && rawRight.count == landmarkCount, "Expected 21 landmarks per hand")

        let (normLeft, scaleLeft) = normalize(landmarks: rawLeft, handedness: .left)
        let (normRight, scaleRight) = normalize(landmarks: rawRight, handedness: .right)

        let featsLeft = extract112(fromNormalized: normLeft)
        let featsRight = extract112(fromNormalized: normRight)

        let avgScale = max(Float(1e-4), (scaleLeft + scaleRight) * 0.5)

        var features = [Float]()
        features.reserveCapacity(dualHandFeatureCount)
        features.append(contentsOf: featsLeft)
        features.append(contentsOf: featsRight)

        // (a) Wrist displacement vector & distance (4 dims)
        let dispWrist = (rawRight[0] - rawLeft[0]) / avgScale
        let distWrist = simd_length(dispWrist)
        features.append(dispWrist.x)
        features.append(dispWrist.y)
        features.append(dispWrist.z)
        features.append(distWrist)

        // (b) Palm center (Middle MCP) displacement vector & distance (4 dims)
        let dispPalm = (rawRight[9] - rawLeft[9]) / avgScale
        let distPalm = simd_length(dispPalm)
        features.append(dispPalm.x)
        features.append(dispPalm.y)
        features.append(dispPalm.z)
        features.append(distPalm)

        // (c) Palm normal relative orientations (3 dims)
        let normalLeft = computePalmNormal(rawLeft)
        let normalRight = computePalmNormal(rawRight)
        let angleNormals = acos(simd_clamp(simd_dot(normalLeft, normalRight), -1.0, 1.0))
        let dispUnit = dispPalm / max(Float(1e-6), distPalm)
        features.append(angleNormals)
        features.append(simd_dot(normalLeft, dispUnit))
        features.append(simd_dot(normalRight, dispUnit))

        // (d) Cross-hand fingertip distances (7 dims)
        for (idxL, idxR) in crossFingertipPairs {
            features.append(simd_distance(rawRight[idxR], rawLeft[idxL]) / avgScale)
        }

        // (e) 2D Bounding Box Overlap & IoU (3 dims)
        let (minL, maxL) = boundingBox2D(rawLeft)
        let (minR, maxR) = boundingBox2D(rawRight)

        let interMin = simd_max(minL, minR)
        let interMax = simd_min(maxL, maxR)
        let interWH = simd_max(simd_float2(0, 0), interMax - interMin)
        let interArea = interWH.x * interWH.y

        let widthL = maxL.x - minL.x
        let heightL = maxL.y - minL.y
        let widthR = maxR.x - minR.x
        let heightR = maxR.y - minR.y

        let areaL = max(Float(1e-6), widthL * heightL)
        let areaR = max(Float(1e-6), widthR * heightR)
        let unionArea = max(Float(1e-6), areaL + areaR - interArea)
        let iou = interArea / unionArea

        let horizOverlap = interWH.x / max(Float(1e-6), min(widthL, widthR))
        let vertOverlap = interWH.y / max(Float(1e-6), min(heightL, heightR))
        features.append(iou)
        features.append(horizOverlap)
        features.append(vertOverlap)

        // (f) Relative height, depth offset, and cross Left-Thumb(4) to Right-Pinky(20) (3 dims)
        let dy = (rawRight[9].y - rawLeft[9].y) / avgScale
        let dz = (rawRight[9].z - rawLeft[9].z) / avgScale
        let crossThumbPinky = simd_distance(rawRight[20], rawLeft[4]) / avgScale
        features.append(dy)
        features.append(dz)
        features.append(crossThumbPinky)

        return features
    }

    // MARK: - Geometry Helpers

    public nonisolated static func computeAngle3D(_ a: simd_float3, _ b: simd_float3, _ c: simd_float3) -> Float {
        let ba = a - b
        let bc = c - b
        let normBA = simd_length(ba)
        let normBC = simd_length(bc)
        if normBA < 1e-7 || normBC < 1e-7 {
            return 0.0
        }
        let cosVal = simd_clamp(simd_dot(ba, bc) / (normBA * normBC), -1.0, 1.0)
        return acos(cosVal)
    }

    public nonisolated static func computePalmNormal(_ pts: [simd_float3]) -> simd_float3 {
        let v1 = pts[5] - pts[0]
        let v2 = pts[17] - pts[0]
        let normal = simd_cross(v1, v2)
        let mag = simd_length(normal)
        if mag < 1e-7 {
            return simd_float3(0, 0, 1)
        }
        return normal / mag
    }

    private nonisolated static func boundingBox2D(_ pts: [simd_float3]) -> (min: simd_float2, max: simd_float2) {
        var minPt = simd_float2(pts[0].x, pts[0].y)
        var maxPt = minPt
        for i in 1..<pts.count {
            let p = simd_float2(pts[i].x, pts[i].y)
            minPt = simd_min(minPt, p)
            maxPt = simd_max(maxPt, p)
        }
        return (minPt, maxPt)
    }
}
