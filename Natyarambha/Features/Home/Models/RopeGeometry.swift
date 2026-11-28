//
//  RopeGeometry.swift
//  Natyarambha
//
//  The Home rope: a Catmull-Rom curve through fixed control points in the
//  402×874 design frame, sampled into an arc-length table so bells can be
//  placed by distance along the rope.
//

import CoreGraphics

nonisolated struct RopeGeometry: Sendable {
    /// Point on the rope plus the local direction (not normalised).
    struct Sample {
        var point: CGPoint
        var direction: CGVector
    }

    static let controlPoints: [CGPoint] = [
        (460, 203), (420, 205), (396, 210), (378, 218), (362, 231), (350, 248), (340, 269.5),
        (321.5, 321.5), (307, 378), (300, 416), (291, 463), (281, 506), (269.5, 537), (250.6, 567),
        (227, 591), (189, 626.5), (156, 669), (137, 700), (120.5, 737.5), (112.5, 766), (109, 804),
        (110, 873), (110, 905)
    ].map { CGPoint(x: $0.0, y: $0.1) }

    static let shared = RopeGeometry()

    /// Gap between bells above the focus (design points of arc length).
    static let spacingAbove: CGFloat = 190
    /// Gap between bells below the focus.
    static let spacingBelow: CGFloat = 290

    private(set) var points: [CGPoint] = []
    private(set) var lengths: [CGFloat] = []
    /// Total arc length.
    private(set) var length: CGFloat = 0
    /// Arc length of the focus position (first sample at y ≥ 492).
    private(set) var focus: CGFloat = 0

    init() {
        let q = Self.controlPoints
        func g(_ i: Int) -> CGPoint { q[max(0, min(q.count - 1, i))] }
        var out: [CGPoint] = []
        for i in 0..<(q.count - 1) {
            let p0 = g(i - 1), p1 = g(i), p2 = g(i + 1), p3 = g(i + 2)
            let n = max(4, Int(ceil(hypot(p2.x - p1.x, p2.y - p1.y) / 2)))
            for k in 0..<n {
                let t = CGFloat(k) / CGFloat(n), t2 = t * t, t3 = t2 * t
                func c(_ a: CGFloat, _ b: CGFloat, _ cc: CGFloat, _ d: CGFloat) -> CGFloat {
                    0.5 * (2 * b + (-a + cc) * t + (2 * a - 5 * b + 4 * cc - d) * t2 + (-a + 3 * b - 3 * cc + d) * t3)
                }
                out.append(CGPoint(x: c(p0.x, p1.x, p2.x, p3.x), y: c(p0.y, p1.y, p2.y, p3.y)))
            }
        }
        out.append(q[q.count - 1])
        var l: [CGFloat] = [0]
        for i in 1..<out.count {
            l.append(l[i - 1] + hypot(out[i].x - out[i - 1].x, out[i].y - out[i - 1].y))
        }
        points = out
        lengths = l
        length = l.last ?? 0
        focus = zip(out, l).first(where: { $0.0.y >= 492 })?.1 ?? 0
    }

    /// Point and direction at arc length `s` (clamped to the rope).
    func at(_ sIn: CGFloat) -> Sample {
        let s = max(0, min(length, sIn))
        var lo = 0, hi = lengths.count - 1
        while hi - lo > 1 {
            let m = (lo + hi) >> 1
            if lengths[m] <= s { lo = m } else { hi = m }
        }
        let a = points[lo], b = points[hi]
        let span = lengths[hi] - lengths[lo]
        let u = span == 0 ? 0 : (s - lengths[lo]) / span
        return Sample(
            point: CGPoint(x: a.x + (b.x - a.x) * u, y: a.y + (b.y - a.y) * u),
            direction: CGVector(dx: b.x - a.x, dy: b.y - a.y)
        )
    }

    /// Arc length of a bell `offset` places from the focus (negative = above).
    func bellArcLength(offset d: CGFloat) -> CGFloat {
        focus + d * (d < 0 ? Self.spacingAbove : Self.spacingBelow)
    }
}
