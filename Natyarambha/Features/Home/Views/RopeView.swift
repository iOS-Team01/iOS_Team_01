//
//  RopeView.swift
//  Natyarambha
//
//  Draws the braided rope along the Home curve. The braid texture is tinted
//  to the theme red once, cut into thin columns, and each column is drawn
//  every 2pt along the rope, rotated to the curve. Scrolling slides the
//  texture so the braid appears to move.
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

struct RopeView: View {
    /// Home scroll position; shifts the braid by 240pt per section.
    let position: Double
    let rope: RopeGeometry

    var body: some View {
        Canvas { ctx, _ in
            let texture = RopeTexture.shared
            guard !texture.columns.isEmpty else { return }
            let period = CGFloat(texture.columns.count)
            let shift = CGFloat(position) * 240
            let k = RopeTexture.pixelsPerPoint
            let half = texture.thickness / 2
            ctx.withCGContext { cg in
                var s: CGFloat = 0
                while s <= rope.length {
                    let a = rope.at(s)
                    let len = hypot(a.direction.dx, a.direction.dy)
                    let tx = len == 0 ? 1 : a.direction.dx / len
                    let ty = len == 0 ? 0 : a.direction.dy / len
                    let sx = ((s + shift) * k + 556).truncatingRemainder(dividingBy: period)
                    let index = Int((sx < 0 ? sx + period : sx)) % texture.columns.count
                    cg.saveGState()
                    cg.concatenate(CGAffineTransform(a: tx, b: ty, c: -ty, d: tx, tx: a.point.x, ty: a.point.y))
                    // CGContext draws images bottom-up; flip so the braid isn't mirrored.
                    cg.scaleBy(x: 1, y: -1)
                    cg.draw(texture.columns[index], in: CGRect(x: 0, y: -half, width: 2.8, height: texture.thickness))
                    cg.restoreGState()
                    s += 2
                }
            }
        }
        .allowsHitTesting(false)
    }
}
