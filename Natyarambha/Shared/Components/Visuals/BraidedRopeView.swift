//
//  BraidedRopeView.swift
//  Natyarambha
//
//  The Home braid drawn along any polyline, in the view's own coordinates.
//

import SwiftUI

struct BraidedRopeView: View {
    /// Rope path for a given size.
    let points: (CGSize) -> [CGPoint]
    var thickness: CGFloat = 10

    var body: some View {
        Canvas { ctx, size in
            let pts = points(size)
            ctx.withCGContext { cg in
                RopeTexture.shared.draw(
                    along: pts,
                    thickness: Array(repeating: thickness, count: pts.count),
                    alpha: Array(repeating: 1, count: pts.count),
                    in: cg
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension BraidedRopeView {
    /// A straight vertical rope down the middle of the view.
    static func vertical(thickness: CGFloat = 10) -> BraidedRopeView {
        BraidedRopeView(points: { size in
            [CGPoint(x: size.width / 2, y: 0), CGPoint(x: size.width / 2, y: size.height)]
        }, thickness: thickness)
    }
}
