//
//  VectorCanvas.swift
//  Natyarambha
//
//  Draws SVG-style line art inside a view box, aspect-fit and centred
//  (SVG's default `xMidYMid meet`). Stroke widths are in view-box units,
//  exactly like inline SVG.
//

import SwiftUI

/// One drawable element of a vector illustration.
nonisolated struct VectorLayer {
    var path: Path
    var stroke: Color?
    var lineWidth: CGFloat = 2
    var dash: [CGFloat] = []
    var fill: Color?
    var opacity: Double = 1

    static func stroke(_ path: Path, _ color: Color, width: CGFloat, dash: [CGFloat] = [], opacity: Double = 1) -> VectorLayer {
        VectorLayer(path: path, stroke: color, lineWidth: width, dash: dash, fill: nil, opacity: opacity)
    }

    static func fill(_ path: Path, _ color: Color, opacity: Double = 1) -> VectorLayer {
        VectorLayer(path: path, stroke: nil, fill: color, opacity: opacity)
    }
}

struct VectorCanvas: View {
    let viewBox: CGRect
    let layers: [VectorLayer]

    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width / viewBox.width, size.height / viewBox.height)
            let tx = (size.width - viewBox.width * s) / 2 - viewBox.minX * s
            let ty = (size.height - viewBox.height * s) / 2 - viewBox.minY * s
            ctx.translateBy(x: tx, y: ty)
            ctx.scaleBy(x: s, y: s)
            for layer in layers {
                var c = ctx
                c.opacity = layer.opacity
                if let fill = layer.fill {
                    c.fill(layer.path, with: .color(fill))
                }
                if let stroke = layer.stroke {
                    c.stroke(
                        layer.path,
                        with: .color(stroke),
                        style: StrokeStyle(lineWidth: layer.lineWidth, lineCap: .round, lineJoin: .round, dash: layer.dash)
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}

extension Path {
    /// SVG `<circle>`.
    nonisolated static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
    }

    /// SVG `<rect rx>`.
    nonisolated static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, rx: CGFloat) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: rx)
    }
}
