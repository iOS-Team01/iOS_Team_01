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
