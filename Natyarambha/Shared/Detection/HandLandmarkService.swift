//
//  HandLandmarkService.swift
//  Natyarambha
//

import CoreGraphics
import CoreVideo
import Foundation
import QuartzCore
import simd

#if canImport(MediaPipeTasksVision)
import MediaPipeTasksVision
#endif

/// Detects up to 2 hands (21 normalized 3D landmarks each) from live camera frames using
/// MediaPipe's `HandLandmarker` (`hand_landmarker.task`).
///
/// For Samyukta (double-hand) targets, when only one hand is found the primary palm is masked out
/// and a second `.image` pass is run so touching or overlapping palms (Anjali, Kapotham, Matsya…)
/// can still be separated.
nonisolated final class HandLandmarkService: @unchecked Sendable {
    /// `true` once the MediaPipe landmarkers were created successfully.
    private(set) var isReady: Bool = false

    private let processingLock = NSLock()

    #if canImport(MediaPipeTasksVision)
    private var videoLandmarker: HandLandmarker?
    private var imageRecoveryLandmarker: HandLandmarker?
    private var lastVideoTimestampMs: Int = -1
    #endif

    init(bundle: Bundle = .main) {
        setupMediaPipe(bundle: bundle)
    }

    private func setupMediaPipe(bundle: Bundle) {
        #if canImport(MediaPipeTasksVision)
        guard let modelPath = bundle.path(forResource: "hand_landmarker", ofType: "task") else {
            print("[HandLandmarkService] hand_landmarker.task not found in bundle.")
            return
        }

        do {
            let videoBase = BaseOptions()
            videoBase.modelAssetPath = modelPath
            let videoOptions = HandLandmarkerOptions()
            videoOptions.baseOptions = videoBase
            videoOptions.runningMode = .video
            videoOptions.numHands = 2
            videoOptions.minHandDetectionConfidence = 0.20
            videoOptions.minHandPresenceConfidence = 0.20
            videoOptions.minTrackingConfidence = 0.20
            videoLandmarker = try HandLandmarker(options: videoOptions)

            // Separate `.image` landmarker used only for the masked-palm recovery pass, so the
            // `.video` tracking state and its monotonic timestamps stay untouched.
            let imageBase = BaseOptions()
            imageBase.modelAssetPath = modelPath
            let imageOptions = HandLandmarkerOptions()
            imageOptions.baseOptions = imageBase
            imageOptions.runningMode = .image
            imageOptions.numHands = 2
            imageOptions.minHandDetectionConfidence = 0.18
            imageOptions.minHandPresenceConfidence = 0.18
            imageRecoveryLandmarker = try HandLandmarker(options: imageOptions)

            isReady = true
        } catch {
            print("[HandLandmarkService] MediaPipe init failed: \(error)")
            videoLandmarker = nil
            imageRecoveryLandmarker = nil
            isReady = false
        }
        #else
        print("[HandLandmarkService] MediaPipeTasksVision is not linked; add the local MediaPipeTasks package.")
        #endif
    }

    /// Detects 1 or 2 hands in a BGRA `CVPixelBuffer`, ordered left-then-right when two are found.
    func detectHands(
        in pixelBuffer: CVPixelBuffer,
        timestampMs: Int,
        isSamyuktaTarget: Bool
    ) -> [TrackedHand] {
        processingLock.lock()
        defer { processingLock.unlock() }

        #if canImport(MediaPipeTasksVision)
        guard let videoLandmarker else { return [] }

        let monotonicTs = max(timestampMs, lastVideoTimestampMs + 1)
        lastVideoTimestampMs = monotonicTs
        let now = CACurrentMediaTime()

        do {
            let mpImage = try MPImage(pixelBuffer: pixelBuffer)
            let result = try videoLandmarker.detect(videoFrame: mpImage, timestampInMilliseconds: monotonicTs)
            let pass1Hands = convertMediaPipeResult(result, timestamp: now)

            if isSamyuktaTarget,
               pass1Hands.count == 1,
               let recovered = runTwoPassPalmRecovery(
                   pixelBuffer: pixelBuffer,
                   primaryHand: pass1Hands[0],
                   timestamp: now
               ) {
                return recovered
            }
            return orderLeftRightIfTwo(pass1Hands)
        } catch {
            print("[HandLandmarkService] MediaPipe detect error: \(error)")
            return []
        }
        #else
        return []
        #endif
    }

    // MARK: - MediaPipe Helpers & Two-Pass Recovery

    #if canImport(MediaPipeTasksVision)
    private func convertMediaPipeResult(_ result: HandLandmarkerResult, timestamp: TimeInterval) -> [TrackedHand] {
        var hands: [TrackedHand] = []
        hands.reserveCapacity(result.landmarks.count)

        for idx in 0..<result.landmarks.count {
            let lmArray = result.landmarks[idx]
            guard lmArray.count == BiomechanicalExtractor.landmarkCount else { continue }

            let points: [simd_float3] = lmArray.map { simd_float3($0.x, $0.y, $0.z) }
            let category = (idx < result.handedness.count) ? result.handedness[idx].first : nil
            let handedness = HandChirality(label: category?.categoryName ?? "Right")
            let score = category?.score ?? 1.0

            hands.append(
                TrackedHand(
                    landmarks: points,
                    handedness: handedness,
                    confidence: score,
                    timestamp: timestamp
                )
            )
        }
        return hands
    }

    private func runTwoPassPalmRecovery(
        pixelBuffer: CVPixelBuffer,
        primaryHand: TrackedHand,
        timestamp: TimeInterval
    ) -> [TrackedHand]? {
        guard let imageRecoveryLandmarker,
              let maskedBuffer = maskPalmRegion(of: pixelBuffer, landmarks: primaryHand.landmarks) else {
            return nil
        }

        do {
            let maskedImage = try MPImage(pixelBuffer: maskedBuffer)
            let result = try imageRecoveryLandmarker.detect(image: maskedImage)
            guard let candidate = convertMediaPipeResult(result, timestamp: timestamp).first else { return nil }

            // The recovered hand must be distinct from the first one (normalized wrist distance > 0.04).
            let w0 = simd_float2(primaryHand.landmarks[0].x, primaryHand.landmarks[0].y)
            let w1 = simd_float2(candidate.landmarks[0].x, candidate.landmarks[0].y)
            guard simd_distance(w0, w1) > 0.04 else { return nil }

            return orderLeftRightIfTwo([primaryHand, candidate])
        } catch {
            return nil
        }
    }
    #endif

    /// Copies a BGRA `CVPixelBuffer` and blacks out the primary palm bounding box (+25px padding)
    /// so overlapping palms are no longer suppressed by the detector's NMS.
    private func maskPalmRegion(of source: CVPixelBuffer, landmarks: [simd_float3]) -> CVPixelBuffer? {
        let width = CVPixelBufferGetWidth(source)
        let height = CVPixelBufferGetHeight(source)
        let pixelFormat = CVPixelBufferGetPixelFormatType(source)
        guard pixelFormat == kCVPixelFormatType_32BGRA, width > 0, height > 0 else { return nil }

        var copyBuffer: CVPixelBuffer?
        let attrs: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true
        ]
        let status = CVPixelBufferCreate(kCFAllocatorDefault, width, height, pixelFormat, attrs as CFDictionary, &copyBuffer)
        guard status == kCVReturnSuccess, let dst = copyBuffer else { return nil }

        CVPixelBufferLockBaseAddress(source, .readOnly)
        CVPixelBufferLockBaseAddress(dst, [])
        defer {
            CVPixelBufferUnlockBaseAddress(dst, [])
            CVPixelBufferUnlockBaseAddress(source, .readOnly)
        }

        guard let srcBase = CVPixelBufferGetBaseAddress(source),
              let dstBase = CVPixelBufferGetBaseAddress(dst) else {
            return nil
        }

        let srcBPR = CVPixelBufferGetBytesPerRow(source)
        let dstBPR = CVPixelBufferGetBytesPerRow(dst)
        let rowBytes = min(srcBPR, dstBPR)
        for y in 0..<height {
            memcpy(dstBase.advanced(by: y * dstBPR), srcBase.advanced(by: y * srcBPR), rowBytes)
        }

        // Palm bounding box from wrist + the four finger-base joints + thumb base.
        let palmIndices = [0, 1, 5, 9, 13, 17]
        var minX = width, minY = height, maxX = 0, maxY = 0
        for idx in palmIndices {
            let px = Int(landmarks[idx].x * Float(width))
            let py = Int(landmarks[idx].y * Float(height))
            minX = min(minX, px)
            minY = min(minY, py)
            maxX = max(maxX, px)
            maxY = max(maxY, py)
        }

        let pad = 25
        let x0 = max(0, minX - pad)
        let y0 = max(0, minY - pad)
        let x1 = min(width, maxX + pad)
        let y1 = min(height, maxY + pad)
        guard x0 < x1, y0 < y1 else { return dst }

        for y in y0..<y1 {
            let rowPtr = dstBase.advanced(by: y * dstBPR).assumingMemoryBound(to: UInt32.self)
            for x in x0..<x1 {
                rowPtr[x] = 0xFF000000 // Opaque black in BGRA
            }
        }

        return dst
    }

    private func orderLeftRightIfTwo(_ hands: [TrackedHand]) -> [TrackedHand] {
        guard hands.count == 2 else { return hands }
        let h0 = hands[0]
        let h1 = hands[1]
        if h0.handedness == .left && h1.handedness == .right { return [h0, h1] }
        if h0.handedness == .right && h1.handedness == .left { return [h1, h0] }
        return h0.landmarks[0].x <= h1.landmarks[0].x ? [h0, h1] : [h1, h0]
    }
}
