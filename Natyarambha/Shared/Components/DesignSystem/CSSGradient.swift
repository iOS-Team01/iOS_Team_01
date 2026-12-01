//
//  CSSGradient.swift
//  Natyarambha
//
//  CSS gradients reproduced exactly (centre, extent and stops), so the
//  surfaces match the prototype.
//

import SwiftUI

/// How far a CSS radial gradient reaches.
enum RadialExtent {
    /// `circle at x y` (default farthest-corner).
    case farthestCorner
    /// `closest-side` (an ellipse touching the nearest sides).
    case closestSide
    /// `circle Npx`.
    case circle(CGFloat)
    /// `W% H%`: radii as fractions of the element size.
    case ellipse(CGFloat, CGFloat)
}

/// `radial-gradient(...)`
struct CSSRadialGradient: View {
    var stops: [Gradient.Stop]
    var center: UnitPoint = .center
    var extent: RadialExtent = .farthestCorner

    var body: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: center.x * size.width, y: center.y * size.height)
            var rx: CGFloat
            var ry: CGFloat
            switch extent {
            case .farthestCorner:
                rx = hypot(max(c.x, size.width - c.x), max(c.y, size.height - c.y))
                ry = rx
            case .closestSide:
                rx = min(c.x, size.width - c.x)
                ry = min(c.y, size.height - c.y)
            case .circle(let r):
                rx = r
                ry = r
            case .ellipse(let fx, let fy):
                rx = fx * size.width
                ry = fy * size.height
            }
            rx = max(rx, 0.5)
            ry = max(ry, 0.5)
            // Draw a circle gradient, then squash it vertically into the ellipse.
            ctx.translateBy(x: c.x, y: c.y)
            ctx.scaleBy(x: 1, y: ry / rx)
            let k = rx / ry
            let big = CGRect(x: -size.width * 4, y: -size.height * 4 * k, width: size.width * 8, height: size.height * 8 * k)
            ctx.fill(
                Path(big),
                with: .radialGradient(Gradient(stops: stops), center: .zero, startRadius: 0, endRadius: rx)
            )
        }
        .allowsHitTesting(false)
    }
}

/// `linear-gradient(<angle>deg, ...)`
struct CSSLinearGradient: View {
    var angle: Double
    var stops: [Gradient.Stop]

    var body: some View {
        Canvas { ctx, size in
            let a = angle * .pi / 180
            let dir = CGPoint(x: sin(a), y: -cos(a))
            let len = abs(size.width * sin(a)) + abs(size.height * cos(a))
            let mid = CGPoint(x: size.width / 2, y: size.height / 2)
            let start = CGPoint(x: mid.x - dir.x * len / 2, y: mid.y - dir.y * len / 2)
            let end = CGPoint(x: mid.x + dir.x * len / 2, y: mid.y + dir.y * len / 2)
            ctx.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .linearGradient(Gradient(stops: stops), startPoint: start, endPoint: end)
            )
        }
        .allowsHitTesting(false)
    }
}

/// The c1 → c2 "orb" surface used all over the prototype. In Practice mode,
/// surfaces listed in the CSS redesign pass switch to the bronze gradient.
struct OrbFill: View {
    @Environment(\.palette) private var palette
    var center: UnitPoint
    /// Location of the c2 stop (e.g. 0.85 for `var(--c2) 85%`).
    var end: Double = 1
    var extent: RadialExtent = .farthestCorner
    /// Whether this surface uses `--grad` in Practice mode.
    var bronzeInPractice: Bool = false

    var body: some View {
        if bronzeInPractice && palette.usesBronze {
            CSSLinearGradient(angle: 158, stops: ThemePalette.bronzeStops)
        } else {
            CSSRadialGradient(
                stops: [.init(color: palette.c1, location: 0), .init(color: palette.c2, location: end)],
                center: center,
                extent: extent
            )
        }
    }
}

extension View {
    /// Approximates CSS `box-shadow: inset 0 0 <blur> <color>`.
    func innerShadow<S: Shape>(_ shape: S, color: Color, blur: CGFloat) -> some View {
        overlay(
            shape
                .stroke(color, lineWidth: blur)
                .blur(radius: blur / 2)
                .clipShape(shape)
                .allowsHitTesting(false)
        )
    }
}
