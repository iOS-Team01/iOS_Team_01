//
//  DancerView.swift
//  Natyarambha
//
//  Draws the dancer. Earned adornments are coloured; the rest are grey. When
//  every adornment is on she turns warm and sparkles. Tapping an ornament
//  reports its id (used by the Adornments page).
//

import SwiftUI

struct DancerView: View {
    /// Ids of adornments being worn.
    let earned: Set<String>
    var highlighted: String?
    /// Ornaments that just unlocked flash briefly.
    var flashing: Set<String> = []

    private var isReady: Bool { earned.count == AdornmentRules.all.count }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !isReady && highlighted == nil && flashing.isEmpty)) { timeline in
            Canvas { ctx, size in
                let box = ProfileDancer.viewBox
                let s = min(size.width / box.width, size.height / box.height)
                ctx.translateBy(x: (size.width - box.width * s) / 2, y: (size.height - box.height * s) / 2)
                ctx.scaleBy(x: s, y: s)
                draw(in: &ctx, time: timeline.date.timeIntervalSinceReferenceDate)
            }
        }
        .animation(.easeInOut(duration: 0.9), value: isReady)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your dancer, \(earned.count) of \(AdornmentRules.all.count) adornments")
    }

    // MARK: Colours

    private var skin: Color { isReady ? Color(hex: 0xB47A52) : Color(hex: 0x8D8688) }
    private var hair: Color { isReady ? Color(hex: 0x1B1112) : Color(hex: 0x3F3A3C) }

    private func color(_ paint: DancerPaint, on: Bool) -> Color {
        switch paint {
        case .skin, .skinStroke: skin
        case .hair: hair
        case .floor: Color.black.opacity(0.45)
        case .creaseStroke: Color.black.opacity(0.28)
        case .gold: on ? Color(hex: 0xE8BD7E) : Color(hex: 0x4A4446)
        case .goldStroke: on ? Color(hex: 0xE8BD7E) : Color(hex: 0x585153)
        case .red: on ? Color(hex: 0xD0283C) : Color(hex: 0x4A4446)
        case .redStroke: on ? Color(hex: 0xD0283C) : Color(hex: 0x585153)
        case .white: on ? Color(hex: 0xFFF7E6) : Color(hex: 0x4A4446)
        case .green: on ? Color(hex: 0x2AA070) : Color(hex: 0x4A4446)
        case .kohlStroke: on ? Color(hex: 0x140B0C) : Color(hex: 0x615A5C)
        case .silk: Color(hex: 0x5F595B)
        case .silk2: Color(hex: 0x565052)
        case .pleatStroke: on ? Color(r: 232, g: 189, b: 126, a: 0.55) : Color(hex: 0x4C4648)
        }
    }

    /// Fill style, with the prototype's gold and silk gradients when worn.
    private func fillStyle(_ paint: DancerPaint, on: Bool, bounds: CGRect) -> GraphicsContext.Shading {
        guard on else { return .color(color(paint, on: false)) }
        switch paint {
        case .gold:
            let c = CGPoint(x: bounds.minX + bounds.width * 0.35, y: bounds.minY + bounds.height * 0.30)
            return .radialGradient(
                Gradient(stops: [.init(color: Color(hex: 0xFFF0C2), location: 0),
                                 .init(color: Color(hex: 0xE8BD7E), location: 0.45),
                                 .init(color: Color(hex: 0xA8702C), location: 1)]),
                center: c, startRadius: 0, endRadius: max(bounds.width, bounds.height) * 0.8
            )
        case .silk:
            return .linearGradient(
                Gradient(colors: [Color(hex: 0xC2263F), Color(hex: 0x6D0F22)]),
                startPoint: CGPoint(x: bounds.minX, y: bounds.minY),
                endPoint: CGPoint(x: bounds.maxX, y: bounds.maxY)
            )
        case .silk2:
            return .linearGradient(
                Gradient(colors: [Color(hex: 0x1F8A69), Color(hex: 0x0D4A3A)]),
                startPoint: CGPoint(x: bounds.midX, y: bounds.minY),
                endPoint: CGPoint(x: bounds.midX, y: bounds.maxY)
            )
        default:
            return .color(color(paint, on: true))
        }
    }

    // MARK: Drawing

    private func drawShape(_ shape: DancerShape, on: Bool, in ctx: inout GraphicsContext) {
        let path = shape.drawn
        if shape.paint.isStroke {
            ctx.stroke(
                path,
                with: .color(color(shape.paint, on: on)),
                style: StrokeStyle(lineWidth: shape.width, lineCap: .round, lineJoin: .round, dash: shape.dash)
            )
        } else {
            ctx.fill(path, with: fillStyle(shape.paint, on: on, bounds: path.boundingRect))
        }
    }

    private func drawOrnament(_ ornament: DancerOrnament, in ctx: inout GraphicsContext, time: Double) {
        let on = earned.contains(ornament.id)
        var layer = ctx
        // Unworn ornaments recede, except the costume pieces.
        if !on && ornament.id != "a4" && ornament.id != "a5" { layer.opacity = 0.62 }
        if highlighted == ornament.id {
            let pulse = 0.5 - 0.5 * cos(time / 1.6 * 2 * .pi)
            layer.addFilter(.brightness(0.7 * pulse))
            layer.addFilter(.shadow(color: Color(hex: 0xFFD98C), radius: 5 * pulse))
        } else if flashing.contains(ornament.id) {
            layer.addFilter(.brightness(0.5))
            layer.addFilter(.shadow(color: Color(hex: 0xFFD98C), radius: 6))
        }
        for shape in ornament.shapes { drawShape(shape, on: on, in: &layer) }
    }

    private func draw(in ctx: inout GraphicsContext, time: Double) {
        drawShape(ProfileDancer.floorShadow, on: true, in: &ctx)
        drawOrnament(ProfileDancer.jasmine, in: &ctx, time: time)
        for shape in ProfileDancer.bodyShapes { drawShape(shape, on: true, in: &ctx) }
        for ornament in ProfileDancer.ornaments { drawOrnament(ornament, in: &ctx, time: time) }

        if isReady {
            for (k, p) in ProfileDancer.sparklePositions.enumerated() {
                let phase = ((time - Double(k) * 0.35) / 2.6).truncatingRemainder(dividingBy: 1)
                let level = 0.5 - 0.5 * cos(max(0, phase) * 2 * .pi)
                var spark = ctx
                spark.opacity = 0.95 * level
                spark.translateBy(x: p.x, y: p.y)
                let scale = 0.4 + 0.6 * level
                spark.scaleBy(x: scale, y: scale)
                spark.fill(ProfileDancer.sparkle, with: .color(Color(hex: 0xFFE3A8)))
            }
        }
    }

}

extension DancerView {
    /// Wraps the dancer so taps map back into figure coordinates.
    struct Interactive: View {
        let earned: Set<String>
        var highlighted: String?
        var flashing: Set<String> = []
        let onTap: (String) -> Void

        var body: some View {
            GeometryReader { geo in
                DancerView(earned: earned, highlighted: highlighted, flashing: flashing)
                    .contentShape(Rectangle())
                    .gesture(
                        SpatialTapGesture().onEnded { value in
                            if let id = ornament(at: value.location, in: geo.size) { onTap(id) }
                        }
                    )
            }
        }

        private func ornament(at location: CGPoint, in size: CGSize) -> String? {
            let box = ProfileDancer.viewBox
            let s = min(size.width / box.width, size.height / box.height)
            let point = CGPoint(
                x: (location.x - (size.width - box.width * s) / 2) / s,
                y: (location.y - (size.height - box.height * s) / 2) / s
            )
            // Topmost first. Thin strokes get a forgiving hit area.
            for ornament in (ProfileDancer.ornaments + [ProfileDancer.jasmine]).reversed() {
                for shape in ornament.shapes {
                    let path = shape.drawn
                    if shape.paint.isStroke {
                        let area = path.strokedPath(StrokeStyle(lineWidth: max(shape.width, 9), lineCap: .round, lineJoin: .round))
                        if area.contains(point) { return ornament.id }
                    } else if path.boundingRect.insetBy(dx: -3, dy: -3).contains(point), path.contains(point) || path.boundingRect.width < 12 {
                        return ornament.id
                    }
                }
            }
            return nil
        }
    }
}
