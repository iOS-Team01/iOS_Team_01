//
//  DancerFigures.swift
//  Natyarambha
//
//  Placeholder dancer line art (the prototype's `fig`), the camera body
//  outline and the lotus ornament.
//

import SwiftUI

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

/// Dancer art for an adavu. The prototype always strokes it in #e8bd7e.
struct DancerFigureView: View {
    let adavu: Int
    var pose: Int = 0
    var lineWidth: CGFloat = 3.4
    var height: CGFloat

    var body: some View {
        VectorCanvas(
            viewBox: DancerFigure.viewBox,
            layers: [.stroke(DancerFigure.path(adavu: adavu, pose: pose), Color(hex: 0xE8BD7E), width: lineWidth)]
        )
        .frame(width: height * 100 / 140, height: height)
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
