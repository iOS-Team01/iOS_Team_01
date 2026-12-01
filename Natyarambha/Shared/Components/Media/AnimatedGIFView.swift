//
//  AnimatedGIFView.swift
//  Natyarambha
//
//  Plays a GIF stored as a data asset. Frames are decoded one at a time as
//  they are shown (not all held in memory), and playback can be slowed down
//  for the step carousel's Normal / Slow / Slower control.
//

import SwiftUI
import ImageIO
import UIKit

/// Decoded GIF timing plus on-demand frame access.
final class GIFSource {
    private let source: CGImageSource
    /// Cumulative end time of each frame, in seconds.
    private let frameEnds: [Double]
    let duration: Double
    let pixelSize: CGSize

    private var cachedIndex = -1
    private var cachedFrame: CGImage?

    init?(assetName: String) {
        guard let data = NSDataAsset(name: assetName)?.data,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) > 0 else { return nil }
        self.source = source

        var ends: [Double] = []
        var t = 0.0
        for i in 0..<CGImageSourceGetCount(source) {
            let props = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [CFString: Any]
            let gif = props?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            var delay = (gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                ?? (gif?[kCGImagePropertyGIFDelayTime] as? Double) ?? 0.1
            // Browsers treat very short delays as 0.1 s; do the same.
            if delay < 0.02 { delay = 0.1 }
            t += delay
            ends.append(t)
        }
        frameEnds = ends
        duration = t

        let first = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        pixelSize = CGSize(width: first?[kCGImagePropertyPixelWidth] as? Double ?? 16,
                           height: first?[kCGImagePropertyPixelHeight] as? Double ?? 9)
    }

    /// The frame showing `time` seconds into a looping playback.
    func frame(at time: Double) -> CGImage? {
        guard duration > 0 else { return nil }
        let t = time.truncatingRemainder(dividingBy: duration)
        let index = frameEnds.firstIndex { t < $0 } ?? (frameEnds.count - 1)
        if index != cachedIndex {
            cachedIndex = index
            cachedFrame = CGImageSourceCreateImageAtIndex(source, index, [kCGImageSourceShouldCache: false] as CFDictionary)
        }
        return cachedFrame
    }
}

struct AnimatedGIFView: View {
    let assetName: String
    /// 1 plays at normal speed, 2 at half speed, and so on.
    var slowdown: Double = 1
    var contentMode: ContentMode = .fill

    @State private var gif: GIFSource?
    @State private var start = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: gif == nil || reduceMotion)) { timeline in
            let elapsed = reduceMotion ? 0 : timeline.date.timeIntervalSince(start) / max(1, slowdown)
            if let frame = gif?.frame(at: elapsed) {
                Image(decorative: frame, scale: 1)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                Color.clear
            }
        }
        .onAppear {
            if gif == nil { gif = GIFSource(assetName: assetName) }
            start = .now
        }
        .onChange(of: slowdown) { _, _ in start = .now }
        .accessibilityHidden(true)
    }
}
