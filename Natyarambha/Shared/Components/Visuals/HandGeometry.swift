//
//  HandGeometry.swift
//  Natyarambha
//
//  Placeholder hand line art for mudras, ported from the prototype's
//  `hgeo` / `hand` / `pairG`. A mudra's code is five digits (thumb then
//  index, middle, ring, little): 1 = straight, 2 = bent, 0 = folded.
//  A trailing "x" spreads the fingers.
//

import SwiftUI

nonisolated enum HandGeometry {

    struct Finger {
        var base: CGPoint
        /// Degrees, clockwise (SVG rotate).
        var angle: CGFloat
        var length: CGFloat
    }

    static let singleViewBox = CGRect(x: 0, y: 0, width: 100, height: 130)
    static let pairViewBox = CGRect(x: 20, y: 0, width: 160, height: 130)

    private static let fingerLengths: [CGFloat] = [34, 38, 34, 27]
    private static let fingerBases: [CGPoint] = [.init(x: 36, y: 74), .init(x: 46, y: 72), .init(x: 56, y: 74), .init(x: 65, y: 78)]

    /// Finger states parsed from a code such as "21111x".
    static func states(_ code: String) -> [Int] {
        Array(code.prefix(5)).map { Int(String($0)) ?? 0 }
    }

    static func fingers(_ code: String) -> [Finger] {
        let st = states(code)
        let spread = code.contains("x")
        let angles: [CGFloat] = spread ? [-15, -5, 5, 15] : [-3, -1, 1, 3]
        var result: [Finger] = []
        let thumb: (CGFloat, CGFloat) = st[0] == 1 ? (-60, 30) : st[0] == 2 ? (-30, 22) : (22, 17)
        result.append(Finger(base: CGPoint(x: 33, y: 98), angle: thumb.0, length: thumb.1))
        for i in 0..<4 {
            var a = angles[i]
            var l = fingerLengths[i]
            if st[i + 1] == 2 {
                l *= 0.62
                a += i < 2 ? 20 : -20
            } else if st[i + 1] == 0 {
                l = 11
            }
            result.append(Finger(base: fingerBases[i], angle: a, length: l))
        }
        return result
    }

    /// One hand: rounded finger bars plus the palm outline.
    static func hand(_ code: String) -> Path {
        var p = Path()
        for f in fingers(code) {
            let t = CGAffineTransform(translationX: f.base.x, y: f.base.y).rotated(by: f.angle * .pi / 180)
            p.addPath(.rect(-4.5, -f.length, 9, f.length, rx: 4.5), transform: t)
        }
        p.addPath(SVGPath.parse("M30 80V100Q30 114 44 114H58Q70 114 70 100V80M43 114v14M57 114v14"))
        return p
    }

    /// Transforms that place the left and right hand of a double-hand mudra.
    static let pairTransforms: [CGAffineTransform] = {
        func tilt(_ t: CGAffineTransform) -> CGAffineTransform {
            t.translatedBy(x: 30, y: 0)
                .translatedBy(x: 50, y: 110)
                .rotated(by: 8 * .pi / 180)
                .translatedBy(x: -50, y: -110)
        }
        return [
            tilt(.identity),
            tilt(CGAffineTransform(translationX: 200, y: 0).scaledBy(x: -1, y: 1))
        ]
    }()

    static func pair(_ code: String) -> Path {
        let single = hand(code)
        var p = Path()
        for t in pairTransforms { p.addPath(single, transform: t) }
        return p
    }
}

/// Renders a mudra's hand art. `pair` draws both hands (Samyukta).
struct HandGlyphView: View {
    let code: String
    var pair: Bool = false
    var color: Color
    var lineWidth: CGFloat = 2.2
    /// Rendered height; width follows the view box aspect ratio.
    var height: CGFloat

    var body: some View {
        let vb = pair ? HandGeometry.pairViewBox : HandGeometry.singleViewBox
        VectorCanvas(
            viewBox: vb,
            layers: [.stroke(pair ? HandGeometry.pair(code) : HandGeometry.hand(code), color, width: lineWidth)]
        )
        .frame(width: height * vb.width / vb.height, height: height)
    }
}
