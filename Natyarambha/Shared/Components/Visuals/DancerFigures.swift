//
//  DancerFigures.swift
//  Natyarambha
//
//  Placeholder dancer line art (the prototype's `fig`), the camera body
//  outline and the lotus ornament.
//

import SwiftUI
import UIKit

nonisolated enum DancerFigure {
    static let viewBox = CGRect(x: 0, y: 0, width: 100, height: 140)

    /// Stick figure for adavu `index`, pose `pose`. Arm angle and knee bend
    /// vary so every adavu and step looks different.
    static func path(adavu index: Int, pose: Int) -> Path {
        let t = Double((index * 37 + pose * 25) % 70) * .pi / 180
        let ax = (30 * cos(t)).rounded()
        let ay = (30 * sin(t)).rounded()
        let l: Double = (index + pose) % 3 == 0 ? 6 : 0
        var p = Path.circle(50, 17, 8)
        p.addPath(SVGPath.parse(
            "M50 27v42M50 36l\(-ax) \(ay - 8)M50 36l\(ax) \(ay - 8)M50 69l-24 22-10 \(37 - l)M50 69l24 22 10 37"
        ))
        return p
    }
}

/// Placement of each adavu's pose photo inside the 100 × 140 figure box
/// (x, y, width, height), as in the prototype's `PHOTO` table.
nonisolated enum AdavuPosePhoto {
    static let frames: [CGRect] = [
        CGRect(x: 15.1, y: 6, width: 69.8, height: 128),
        CGRect(x: 0, y: 43, width: 100, height: 91),
        CGRect(x: 0, y: 35, width: 100, height: 99),
        CGRect(x: 2.6, y: 6, width: 94.7, height: 128),
        CGRect(x: 0, y: 13.9, width: 100, height: 120.1),
        CGRect(x: 16.7, y: 6, width: 66.6, height: 128),
        CGRect(x: 0, y: 12.4, width: 100, height: 121.6),
        CGRect(x: 11, y: 6, width: 78.1, height: 128),
        CGRect(x: 29.8, y: 6, width: 40.3, height: 128),
        CGRect(x: 0, y: 59, width: 100, height: 75),
        CGRect(x: 30.3, y: 6, width: 39.4, height: 128),
        CGRect(x: 15.1, y: 6, width: 69.8, height: 128)
    ]

    static func imageName(adavu: Int) -> String { "AdavuPose\(adavu % 12)" }
}

/// Dancer art for an adavu: the pre-rendered pose photo with a transparent
/// background. Odd steps are mirrored, like the prototype's `fig(i, k)`.
/// Falls back to the gold line figure if the photo is missing.
struct DancerFigureView: View {
    let adavu: Int
    var pose: Int = 0
    var lineWidth: CGFloat = 3.4
    var height: CGFloat

    var body: some View {
        let width = height * 100 / 140
        let scale = height / 140
        let frame = AdavuPosePhoto.frames[adavu % 12]

        Group {
            if UIImage(named: AdavuPosePhoto.imageName(adavu: adavu)) != nil {
                ZStack(alignment: .topLeading) {
                    Color.clear
                    // `preserveAspectRatio="xMidYMax meet"`: fit, centred, bottom-aligned.
                    Image(AdavuPosePhoto.imageName(adavu: adavu))
                        .resizable()
                        .scaledToFit()
                        .frame(width: frame.width * scale, height: frame.height * scale, alignment: .bottom)
                        .offset(x: frame.minX * scale, y: frame.minY * scale)
                }
                .scaleEffect(x: pose % 2 == 1 ? -1 : 1, y: 1)
            } else {
                VectorCanvas(
                    viewBox: DancerFigure.viewBox,
                    layers: [.stroke(DancerFigure.path(adavu: adavu, pose: pose), Color(hex: 0xE8BD7E), width: lineWidth)]
                )
            }
        }
        .frame(width: width, height: height)
        .accessibilityHidden(true)
    }
}

/// Dashed full-body outline shown in the adavu camera.
struct BodyGuideView: View {
    var body: some View {
        var p = Path.circle(50, 18, 11)
        p.addPath(SVGPath.parse("M50 30v6M30 44q20-8 40 0l5 50-9 2-3 44h-8v54h-9V140h-8V96l-9-2z"))
        return VectorCanvas(
            viewBox: CGRect(x: 0, y: 0, width: 100, height: 200),
            layers: [.stroke(p, .white, width: 1.5, dash: [4, 5])]
        )
    }
}

/// Three-petal lotus ornament (viewBox 40×30).
struct LotusOrnament: View {
    var color: Color

    var body: some View {
        VectorCanvas(
            viewBox: CGRect(x: 0, y: 0, width: 40, height: 30),
            layers: [.stroke(
                SVGPath.parse("M20 28C14 20 14 10 20 2C26 10 26 20 20 28ZM20 28C10 26 4 20 2 12C10 12 16 18 20 28ZM20 28C30 26 36 20 38 12C30 12 24 18 20 28Z"),
                color,
                width: 1.3
            )]
        )
    }
}
