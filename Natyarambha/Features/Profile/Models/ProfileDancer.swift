//
//  ProfileDancer.swift
//  Natyarambha
//
//  The Profile's dancer, ported from the prototype's inline SVG (240 × 330
//  view box). The body is grey; each adornment is a group of shapes that
//  colours in once it is earned. Left-side drawings are mirrored to the right.
//

import SwiftUI

nonisolated enum DancerPaint: Sendable {
    // Fills
    case skin, hair, floor, gold, red, white, green, silk, silk2
    // Strokes
    case skinStroke, goldStroke, redStroke, kohlStroke, pleatStroke, creaseStroke

    var isStroke: Bool {
        switch self {
        case .skinStroke, .goldStroke, .redStroke, .kohlStroke, .pleatStroke, .creaseStroke: true
        default: false
        }
    }
}

nonisolated struct DancerShape: Sendable {
    let path: Path
    let paint: DancerPaint
    var width: CGFloat = 1
    var dash: [CGFloat] = []
    var mirrored = false

    /// The drawn path, flipped across the figure's centre line if mirrored.
    var drawn: Path {
        mirrored ? path.applying(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 240, ty: 0)) : path
    }
}

nonisolated struct DancerOrnament: Sendable {
    let id: String
    let shapes: [DancerShape]
}

nonisolated enum ProfileDancer {
    static let viewBox = CGSize(width: 240, height: 330)

    // MARK: Builders

    private static func fill(_ paint: DancerPaint, _ d: String) -> DancerShape {
        DancerShape(path: SVGPath.parse(d), paint: paint)
    }

    private static func stroke(_ paint: DancerPaint, _ d: String, _ width: CGFloat, dash: [CGFloat] = []) -> DancerShape {
        DancerShape(path: SVGPath.parse(d), paint: paint, width: width, dash: dash)
    }

    private static func circle(_ paint: DancerPaint, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> DancerShape {
        DancerShape(path: .circle(cx, cy, r), paint: paint)
    }

    private static func ringShape(_ paint: DancerPaint, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ width: CGFloat) -> DancerShape {
        DancerShape(path: .circle(cx, cy, r), paint: paint, width: width)
    }

    private static func ellipse(_ paint: DancerPaint, _ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, width: CGFloat? = nil) -> DancerShape {
        let p = Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
        return DancerShape(path: p, paint: paint, width: width ?? 1)
    }

    private static func line(_ paint: DancerPaint, _ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ width: CGFloat) -> DancerShape {
        var p = Path()
        p.move(to: CGPoint(x: x1, y: y1))
        p.addLine(to: CGPoint(x: x2, y: y2))
        return DancerShape(path: p, paint: paint, width: width)
    }

    /// The shapes plus their mirror image (`MIR`).
    private static func mirrored(_ shapes: [DancerShape]) -> [DancerShape] {
        shapes + shapes.map { var s = $0; s.mirrored = true; return s }
    }

    // MARK: Body (always drawn, never an ornament)

    static let floorShadow = ellipse(.floor, 120, 305, 70, 9)

    /// Layers drawn before ornament groups that sit under the body.
    static let bodyShapes: [DancerShape] = {
        let hand = [
            fill(.skin, "M27.2 95.5 Q24.6 84 25.4 66 Q25.8 61.8 30.4 61.8 Q35 61.8 35.2 66 L35.6 82.4 Q39.4 80.6 40.6 84.6 Q39.4 91.6 36.6 96.4 Z"),
            stroke(.creaseStroke, "M27.8 64.4 L28 79 M30.4 63.6 L30.4 79 M32.9 64.2 L32.8 79", 0.7)
        ]
        let foot = [fill(.skin, "M90 288 Q82 295 70.5 297.5 Q65.5 299.6 69.5 302.6 L96.5 302.6 Q105.5 301 105.5 291 Z")]
        return [
            fill(.hair, "M98 56 Q95 24 120 22.5 Q145 24 142 56 Q141 62 138 64 L137 50 Q134 36 120 35.5 Q106 36 103 50 L102 64 Q99 62 98 56Z"),
            stroke(.skinStroke, "M102 90 L64 92.2 L35 90.4 M138 90 L176 92.2 L205 90.4", 9.6)
        ] + mirrored(hand) + [
            fill(.skin, "M113 66 L113 84 L127 84 L127 66Z"),
            ellipse(.skin, 103.6, 53.5, 3, 5),
            ellipse(.skin, 136.4, 53.5, 3, 5),
            ellipse(.skin, 120, 52, 16, 19),
            fill(.hair, "M104 47 Q105 33 120 32.4 Q135 33 136 47 Q133 38.5 120 38 Q107 38.5 104 47Z"),
            fill(.skin, "M104.5 118 L135.5 118 L133.5 148 L106.5 148Z")
        ] + mirrored(foot)
    }()

    // MARK: Ornaments, in drawing order

    /// Jasmine in the hair draws first, behind the head.
    static let jasmine: DancerOrnament = {
        let flowers = (0..<11).map { k -> DancerShape in
            let a = (200 + Double(k) * 14) * .pi / 180
            return circle(.white, CGFloat(120 + 25 * cos(a)), CGFloat(46 + 25 * sin(a)), 2.6)
        }
        return DancerOrnament(id: "h5", shapes: flowers)
    }()

    static let ornaments: [DancerOrnament] = {
        func bells(_ y0: CGFloat, _ x0: CGFloat, _ n: Int, _ dx: CGFloat, _ dy: CGFloat) -> [DancerShape] {
            (0..<n).map { k in circle(.gold, x0 + CGFloat(k) * dx, y0 + CGFloat(k) * dy, 2.1) }
        }

        let pleats = (-3...3).map { k -> DancerShape in
            let kk = CGFloat(k)
            return line(.pleatStroke, 120 + kk * 1.9, 160, 120 + kk * 10.2, 238 + abs(kk) * -0.9, 0.9)
        }

        let sun: [DancerShape] = {
            var list = [circle(.gold, 108.5, 32, 4), circle(.red, 108.5, 32, 1.6)]
            for k in 0..<8 {
                let a = Double(k) * .pi / 4
                list.append(line(.goldStroke,
                                 108.5 + 5.4 * CGFloat(cos(a)), 32 + 5.4 * CGFloat(sin(a)),
                                 108.5 + 7 * CGFloat(cos(a)), 32 + 7 * CGFloat(sin(a)), 1.2))
            }
            return list
        }()
        let moon = fill(.gold, "M134.6 27.6 A5 5 0 1 0 134.6 36.4 A4 4 0 1 1 134.6 27.6Z")

        return [
            DancerOrnament(id: "a4", shapes: [
                fill(.silk, "M99 86.6 Q120 82 141 86.6 L142.5 96 Q141.5 111 136 119.5 L104 119.5 Q98.5 111 97.5 96Z"),
                fill(.silk, "M97 85.6 L91 85.8 L91 95.6 L97.5 95.6Z M143 85.6 L149 85.8 L149 95.6 L142.5 95.6Z"),
                fill(.silk2, "M101 87.4 L112.6 86.2 L139.4 117.6 L128.6 120Z"),
                stroke(.goldStroke, "M101 87.4 L128.6 120 M112.6 86.2 L139.4 117.6", 1.5),
                fill(.silk, "M106 154 Q120 159 134 154 L147 177 L93 177Z")
            ] + mirrored([
                fill(.silk, "M95 165 L57 215 Q52 222 59 228 L90.6 290.6 L106 283.4 L75 224 L114 179 Z"),
                stroke(.goldStroke, "M88.6 287 L104.6 279.8", 3)
            ])),
            DancerOrnament(id: "a5", shapes: [
                fill(.silk2, "M109 158 L131 158 L156 236 Q120 249 84 236Z")
            ] + pleats + [
                stroke(.goldStroke, "M85.6 233.4 Q120 246 154.4 233.4", 4)
            ]),
            DancerOrnament(id: "a3", shapes: [
                fill(.gold, "M106 145.6 Q120 151 134 145.6 L134.6 154 Q120 159.6 105.4 154Z"),
                circle(.red, 120, 153.4, 3.4),
                ringShape(.goldStroke, 120, 153.4, 5, 1.2)
            ]),
            DancerOrnament(id: "a1", shapes: mirrored(bells(290.2, 89, 5, 4.3, -1.7) + bells(294.6, 90.6, 4, 4.3, -1.7))),
            DancerOrnament(id: "a2", shapes: mirrored([
                stroke(.redStroke, "M69.4 302.6 L96.5 302.6 Q105.5 301 105.5 293", 2.4),
                circle(.red, 68.6, 300.4, 1.6)
            ])),
            DancerOrnament(id: "m1", shapes: mirrored([
                fill(.red, "M26.3 69 L26.2 66.5 Q26.6 62.6 30.6 62.6 Q34.6 62.6 34.6 66.5 L34.7 69 Q30.6 71 26.3 69Z"),
                stroke(.redStroke, "M27.6 93.5 Q25.6 82 26.4 72", 1.6)
            ])),
            DancerOrnament(id: "m2", shapes: mirrored([
                ellipse(.goldStroke, 38.5, 90.6, 1.8, 5.6, width: 1.7),
                ellipse(.redStroke, 41.6, 90.6, 1.8, 5.7, width: 1.7),
                ellipse(.goldStroke, 44.7, 90.7, 1.8, 5.8, width: 1.7)
            ])),
            DancerOrnament(id: "m3", shapes: mirrored([
                stroke(.goldStroke, "M79.5 85.6 L79.5 96", 2.1),
                stroke(.goldStroke, "M85.5 85.8 L85.5 96.2", 2.1),
                stroke(.goldStroke, "M79.5 86.6 L82.5 91.4 L85.5 86.6", 2.1),
                circle(.red, 82.5, 88.4, 1.6)
            ])),
            DancerOrnament(id: "m4", shapes: mirrored([
                circle(.gold, 30.6, 80.5, 2.2),
                circle(.red, 30.6, 80.5, 1)
            ])),
            DancerOrnament(id: "t4", shapes: [
                stroke(.goldStroke, "M106.5 84 Q120 117 133.5 84", 1.8),
                ellipse(.gold, 120, 107.6, 4.4, 5.4),
                circle(.red, 120, 107.6, 2)
            ]),
            DancerOrnament(id: "t3", shapes: [
                stroke(.goldStroke, "M111.6 79.5 Q120 88 128.4 79.5", 3.4),
                circle(.red, 120, 85.2, 2.1),
                circle(.green, 115, 83.6, 1.4),
                circle(.green, 125, 83.6, 1.4)
            ]),
            DancerOrnament(id: "t2", shapes: mirrored([
                stroke(.goldStroke, "M102.6 57.5 Q96.5 48 104.5 37.5", 1.7, dash: [0.1, 2.6])
            ])),
            DancerOrnament(id: "t1", shapes: mirrored([
                circle(.gold, 103.4, 59, 1.9),
                fill(.gold, "M99.6 66.4 Q103.4 59.4 107.2 66.4 Z"),
                circle(.gold, 100.6, 68, 1),
                circle(.gold, 103.4, 68.6, 1),
                circle(.gold, 106.2, 68, 1)
            ])),
            DancerOrnament(id: "h3", shapes: [
                stroke(.kohlStroke, "M109.4 51.6 Q113.6 48.6 117.6 51.6 Q113.6 54 109.4 51.6 M122.4 51.6 Q126.4 48.6 130.6 51.6 Q126.4 54 122.4 51.6", 1.6),
                stroke(.kohlStroke, "M109 47.4 Q113.4 44.6 117.4 46.6 M122.6 46.6 Q126.6 44.6 131 47.4", 1.2),
                circle(.red, 120, 45.4, 1.5),
                fill(.red, "M116.6 62.4 Q120 61 123.4 62.4 Q120 65.2 116.6 62.4Z")
            ]),
            DancerOrnament(id: "h4", shapes: [
                ringShape(.goldStroke, 116.6, 59.2, 1.6, 1.1),
                circle(.gold, 123.4, 57.8, 1)
            ]),
            DancerOrnament(id: "h1", shapes: [
                stroke(.goldStroke, "M120 23 L120 37", 1.8),
                fill(.gold, "M120 36.4 Q123.4 40 120 43.6 Q116.6 40 120 36.4Z"),
                circle(.red, 120, 40, 1.2),
                stroke(.goldStroke, "M120 37.6 Q111 36 104.6 40.6 M120 37.6 Q129 36 135.4 40.6", 1.1, dash: [0.1, 2.2])
            ]),
            DancerOrnament(id: "h2", shapes: sun + [moon])
        ]
    }()

    static let sparklePositions: [CGPoint] = [
        CGPoint(x: 52, y: 60), CGPoint(x: 188, y: 58), CGPoint(x: 40, y: 150), CGPoint(x: 200, y: 150),
        CGPoint(x: 70, y: 250), CGPoint(x: 172, y: 252), CGPoint(x: 120, y: 12)
    ]

    static let sparkle = SVGPath.parse("M0 -6 L1.4 -1.4 L6 0 L1.4 1.4 L0 6 L-1.4 1.4 L-6 0 L-1.4 -1.4Z")
}
