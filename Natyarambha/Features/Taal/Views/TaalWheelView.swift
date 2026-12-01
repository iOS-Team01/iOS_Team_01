//
//  TaalWheelView.swift
//  Natyarambha
//
//  The ring of stomp beads (#w2 / #w3 / #w4). Clap beads are filled, wave
//  beads are dashed, and a sweeper line turns with the stomp clock.
//

import SwiftUI

struct TaalWheelView: View {
    @Environment(\.palette) private var palette

    let pattern: TaalPattern
    let activeIndex: Int?
    let stompCount: Int
    let isPlaying: Bool
    /// Small caption, serif title and big number in the middle when idle.
    let idleCaption: String
    let idleTitle: String
    let idleNumber: Int
    var size: CGFloat = 250
    var compact = false
    let onTapBead: (Int) -> Void

    @State private var tapped: Int?

    private let radius: CGFloat = 118

    private var beadRadius: CGFloat {
        switch pattern.beats.count {
        case ...12: 19
        case ...24: 14
        case ...40: 9
        case ...64: 6
        default: 4.5
        }
    }

    var body: some View {
        ZStack {
            Canvas { ctx, canvasSize in
                let s = canvasSize.width / 300
                ctx.scaleBy(x: s, y: s)
                draw(in: &ctx)
            }
            .frame(width: size, height: size)
            .contentShape(Rectangle())
            .onTapGesture { location in
                handleTap(at: location)
            }

            centre
                .allowsHitTesting(false)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(idleTitle), \(pattern.beats.count) counts")
    }

    // MARK: Geometry

    private func angle(_ index: Double) -> Double {
        index / Double(max(1, pattern.beats.count)) * 2 * .pi - .pi / 2
    }

    private func position(of index: Int) -> CGPoint {
        let a = angle(Double(index))
        return CGPoint(x: 150 + radius * cos(a), y: 150 + radius * sin(a))
    }

    private func handleTap(at location: CGPoint) {
        let s = size / 300
        let point = CGPoint(x: location.x / s, y: location.y / s)
        let hit = pattern.beats.indices.min { lhs, rhs in
            distance(point, position(of: lhs)) < distance(point, position(of: rhs))
        }
        guard let hit, distance(point, position(of: hit)) <= beadRadius + 10 else { return }
        tapped = hit
        onTapBead(hit)
        Task {
            try? await Task.sleep(for: .milliseconds(160))
            if tapped == hit { tapped = nil }
        }
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }

    // MARK: Drawing

    private func draw(in ctx: inout GraphicsContext) {
        let sr = beadRadius
        let centre = CGPoint(x: 150, y: 150)

        // Dotted track.
        ctx.stroke(
            Path(ellipseIn: CGRect(x: 150 - radius, y: 150 - radius, width: radius * 2, height: radius * 2)),
            with: .color(palette.line),
            style: StrokeStyle(lineWidth: 1, dash: [2, 6])
        )

        // Sweeper.
        if isPlaying {
            var line = Path()
            line.move(to: CGPoint(x: 150, y: 82))
            line.addLine(to: CGPoint(x: 150, y: 150 - radius + sr))
            let turn = Double(stompCount) / Double(max(1, pattern.beats.count)) * 2 * .pi
            var rotated = ctx
            rotated.translateBy(x: centre.x, y: centre.y)
            rotated.rotate(by: .radians(turn))
            rotated.translateBy(x: -centre.x, y: -centre.y)
            rotated.stroke(line, with: .color(palette.acc.opacity(0.7)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        }

        // Anga dividers.
        for index in pattern.separators {
            let a = angle(Double(index) - 0.5)
            var divider = Path()
            divider.move(to: CGPoint(x: 150 + (radius - sr - 9) * cos(a), y: 150 + (radius - sr - 9) * sin(a)))
            divider.addLine(to: CGPoint(x: 150 + (radius + sr + 9) * cos(a), y: 150 + (radius + sr + 9) * sin(a)))
            ctx.stroke(divider, with: .color(palette.acc.opacity(0.5)), lineWidth: 1)
        }

        // Beads.
        for beat in pattern.beats {
            let p = position(of: beat.id)
            let lit = activeIndex == beat.id || tapped == beat.id
            let r = lit ? sr * 1.4 : sr
            let rect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
            let circle = Path(ellipseIn: rect)

            var layer = ctx
            if lit { layer.addFilter(.shadow(color: palette.acc, radius: 8)) }
            switch beat.action {
            case .clap:
                layer.fill(circle, with: .color(palette.acc))
            case .wave:
                layer.stroke(circle, with: .color(palette.acc), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
            case .finger:
                layer.fill(circle, with: .color(palette.c2))
                layer.stroke(circle, with: .color(palette.line), lineWidth: 1.5)
            }

            if sr >= 11 {
                let text = Text("\(beat.label)")
                    .font(.system(size: sr > 15 ? 13 : 10, weight: .semibold))
                    .foregroundStyle(beat.action == .clap ? palette.on : .white)
                ctx.draw(text, at: p)
            }
        }
    }

    // MARK: Centre

    private var centre: some View {
        let caption = isPlaying ? (activeBeat?.action.label ?? idleCaption) : idleCaption
        let number = isPlaying ? (activeIndex.map { $0 + 1 } ?? idleNumber) : idleNumber
        return VStack(spacing: 2) {
            Text(caption.uppercased())
                .cssFont(11, .regular, tracking: 0.2)
                .foregroundStyle(palette.acc)
            Text(idleTitle)
                .font(.system(size: compact ? 20 : 26, weight: .semibold, design: .serif))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text("\(number)")
                .font(.system(size: compact ? 34 : 48, weight: .ultraLight))
                .foregroundStyle(palette.acc)
                .keyframeAnimator(initialValue: 1.0, trigger: stompCount) { content, scale in
                    content.scaleEffect(isPlaying ? scale : 1)
                } keyframes: { _ in
                    LinearKeyframe(1.18, duration: 0.001)
                    LinearKeyframe(1.0, duration: 0.18)
                }
        }
        .frame(width: 150)
    }

    private var activeBeat: TaalBeat? {
        guard let activeIndex, pattern.beats.indices.contains(activeIndex) else { return nil }
        return pattern.beats[activeIndex]
    }
}
