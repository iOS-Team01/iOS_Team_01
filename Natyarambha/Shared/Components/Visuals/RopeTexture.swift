//
//  RopeTexture.swift
//  Natyarambha
//
//  The braided red rope used on Home and around the Mudra globes. The braid
//  image is tinted to the theme red once and cut into thin columns; a rope is
//  drawn by stamping those columns along a path, rotated to follow it.
//

import SwiftUI
import UIKit

/// Tinted braid texture, sliced into columns.
final class RopeTexture {
    static let shared = RopeTexture()

    /// Texture pixels per design point along the rope (1 / (.683 × .66)).
    static let pixelsPerPoint: CGFloat = 1 / (0.683 * 0.66)
    /// Rope thickness in design points.
    let thickness: CGFloat
    /// One column per texture pixel across the repeating period.
    let columns: [CGImage]

    private init() {
        guard let source = UIImage(named: "RopeBraid")?.cgImage ?? AppAssets.ropeBraidCGImage,
              let tinted = Self.tint(source) else {
            thickness = 0
            columns = []
            return
        }
        thickness = CGFloat(tinted.height) * 0.683 * 0.66
        // The braid repeats across the first half of the strip.
        let period = tinted.width / 2
        let columnWidth = Int((Self.pixelsPerPoint * 2.8).rounded())
        columns = (0..<period).compactMap { x in
            tinted.cropping(to: CGRect(x: x, y: 0, width: min(columnWidth, tinted.width - x), height: tinted.height))
        }
    }

    /// Recolours the braid to #a3231b × 0.79, keeping its light and shade.
    private static func tint(_ image: CGImage) -> CGImage? {
        let w = image.width, h = image.height
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(
            data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))

        let target: [Double] = [163, 35, 27].map { $0 * 0.79 }
        var sum = 0.0, count = 0.0
        for i in stride(from: 0, to: pixels.count, by: 4) where pixels[i + 3] > 200 {
            sum += 0.299 * Double(pixels[i]) + 0.587 * Double(pixels[i + 1]) + 0.114 * Double(pixels[i + 2])
            count += 1
        }
        let mean = count > 0 && sum > 0 ? sum / count : 1
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let alpha = Double(pixels[i + 3]) / 255
            guard alpha > 0 else { continue }
            // Un-premultiply, tint by relative luminance, re-premultiply.
            let r = Double(pixels[i]) / alpha, g = Double(pixels[i + 1]) / alpha, b = Double(pixels[i + 2]) / alpha
            let k = (0.299 * r + 0.587 * g + 0.114 * b) / mean
            pixels[i] = UInt8(min(255, target[0] * k) * alpha)
            pixels[i + 1] = UInt8(min(255, target[1] * k) * alpha)
            pixels[i + 2] = UInt8(min(255, target[2] * k) * alpha)
        }
        return ctx.makeImage()
    }
}

extension RopeTexture {
    /// Stamps the braid along a polyline.
    ///
    /// - Parameters:
    ///   - points: Path vertices in drawing coordinates.
    ///   - thickness: Rope thickness at each vertex (perspective can vary it).
    ///   - alpha: Opacity at each vertex (the far side of a globe fades).
    ///   - offset: Slides the braid along the rope, in points.
    func draw(along points: [CGPoint], thickness: [CGFloat], alpha: [CGFloat], offset: CGFloat = 0, in cg: CGContext) {
        guard !columns.isEmpty, points.count > 1, self.thickness > 0 else { return }
        let period = CGFloat(columns.count)
        let k = Self.pixelsPerPoint
        var travelled: CGFloat = 0

        for i in 0..<(points.count - 1) {
            let p0 = points[i], p1 = points[i + 1]
            let dx = p1.x - p0.x, dy = p1.y - p0.y
            let length = hypot(dx, dy)
            guard length > 0.01 else { continue }
            let tx = dx / length, ty = dy / length
            let t = (thickness[i] + thickness[i + 1]) / 2
            let f = t / self.thickness
            let step = max(1, 2 * f)
            cg.setAlpha((alpha[i] + alpha[i + 1]) / 2)

            var s: CGFloat = 0
            while s < length {
                // Texture position measured in unscaled rope points.
                let u = ((travelled + s + offset) / f * k).truncatingRemainder(dividingBy: period)
                let index = Int(u < 0 ? u + period : u) % columns.count
                cg.saveGState()
                cg.concatenate(CGAffineTransform(a: tx, b: ty, c: -ty, d: tx, tx: p0.x + tx * s, ty: p0.y + ty * s))
                // CGContext draws images bottom-up; flip so the braid isn't mirrored.
                cg.scaleBy(x: 1, y: -1)
                cg.draw(columns[index], in: CGRect(x: 0, y: -t / 2, width: 2.8 * f, height: t))
                cg.restoreGState()
                s += step
            }
            travelled += length
        }
        cg.setAlpha(1)
    }
}
