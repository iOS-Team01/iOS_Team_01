//
//  BellLayout.swift
//  Natyarambha
//
//  Where each Home bell and its label sit for a given scroll position.
//

import CoreGraphics

nonisolated struct BellLayout {
    /// Bell base width and aspect (bell image is 300×355).
    static let baseWidth: CGFloat = 124
    static let aspect: CGFloat = 355.0 / 300.0

    /// Hanging point on the rope (top of the bell's loop).
    var anchor: CGPoint
    var width: CGFloat
    var height: CGFloat
    var opacity: Double
    /// Distance from the focus, in bells.
    var distance: CGFloat
    /// Label: true = left of the rope (bells above the focus).
    var labelOnLeft: Bool
    /// Label anchor: right edge (left labels) or left edge (right labels), vertical centre.
    var labelAnchor: CGPoint
    var labelOpacity: Double

    /// Bell `index` when the rope is scrolled to position `hp`.
    static func make(index: Int, position hp: Double, rope: RopeGeometry) -> BellLayout {
        let d = CGFloat(Double(index) - hp)
        let a = abs(d)
        let w = baseWidth * (1 - min(a, 1) * 0.49)
        let h = w * aspect
        let s = rope.bellArcLength(offset: d)
        let pt = rope.at(s).point
        let opacity = a <= 1 ? 1 - a * 0.34 : max(0, 0.66 - (a - 1) * 1.32)
        let labelAnchor: CGPoint
        if d < 0 {
            let q = rope.at(s + h * 0.95).point
            labelAnchor = CGPoint(x: q.x - 14, y: q.y)
        } else {
            labelAnchor = CGPoint(x: pt.x + w / 2 + 6, y: pt.y + h * 0.42)
        }
        return BellLayout(
            anchor: pt,
            width: w,
            height: h,
            opacity: Double(opacity),
            distance: d,
            labelOnLeft: d < 0,
            labelAnchor: labelAnchor,
            labelOpacity: Double(min(1, a * 3))
        )
    }

    /// The image frame (pivot sits 9% down from the top).
    var imageFrame: CGRect {
        CGRect(x: anchor.x - width / 2, y: anchor.y - height * 0.09, width: width, height: height)
    }
}
