//
//  TaalLandingView.swift
//  Natyarambha
//
//  Taalam hub: three brushed-gold bowls hung on red ropes. Tap one to strike
//  it, then open its screen.
//

import SwiftUI

struct TaalLandingView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: TaalFlowViewModel

    @State private var jatiHit: Date?
    @State private var saptaHit: Date?
    @State private var nadaiHit: Date?

    private let stageSize = CGSize(width: 360, height: 520)

    var body: some View {
        ZStack(alignment: .top) {
            palette.bg
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back to Home") {
                        viewModel.back()
                    }
                    Spacer()
                    GlassIconButton(icon: .info, accessibilityLabel: "About Taalam") {
                        viewModel.showAbout()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                ScreenHeader(eyebrow: "Explore", title: "Taalam", subtitle: "The rhythm that holds the dance")
                    .padding(.horizontal, 24)
                    .padding(.top, 14)

                GeometryReader { geo in
                    let horizontalScale = (geo.size.width - 16) / stageSize.width
                    let verticalScale = geo.size.height / stageSize.height
                    let scale = max(0.5, min(1.12, min(horizontalScale, verticalScale)))
                    let scaledHeight = stageSize.height * scale
                    let yOffset = max(0, (geo.size.height - scaledHeight) * 0.25)

                    stage
                        .scaleEffect(scale, anchor: .top)
                        .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                        .offset(y: yOffset)
                }
                .padding(.top, 6)
                .ignoresSafeArea(edges: .bottom)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    // MARK: Stage

    private var stage: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
                .frame(width: stageSize.width, height: stageSize.height)

            // Jati hangs from the beam with Nadai hung under it (drawn first so
            // the Jati bowl covers the top of Nadai's rope).
            SwingingHang(period: 7, delay: 0, hitDate: jatiHit) {
                ZStack(alignment: .topLeading) {
                    SwingingHang(period: 6, delay: 2.4, hitDate: nadaiHit) {
                        medallion(title: "Nadai", fontSize: 25, size: 127, ropeHeight: 88, knotTop: 78, top: 90) {
                            tap(.nadai, frequency: 880, hit: $nadaiHit)
                        }
                    }
                    .offset(x: -29, y: 280)

                    medallion(title: "Jati", fontSize: 46, size: 220, ropeHeight: 62, knotTop: 54, top: 66) {
                        tap(.jati, frequency: 520, hit: $jatiHit)
                    }
                }
            }
            .offset(x: 245)

            SwingingHang(period: 8, delay: 3.5, hitDate: saptaHit) {
                medallion(title: "Sapta\nTala", fontSize: 29, size: 164, ropeHeight: 240, knotTop: 228, top: 240) {
                    tap(.saptaTala, frequency: 660, hit: $saptaHit)
                }
            }
            .offset(x: 87)
        }
        .frame(width: stageSize.width, height: stageSize.height, alignment: .topLeading)
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: 34 / stageSize.height),
                    .init(color: .black, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: stageSize.width + 200, height: stageSize.height + 300)
            .frame(width: stageSize.width, height: stageSize.height, alignment: .top)
        )
    }

    private func tap(_ route: TaalRoute, frequency: Double, hit: Binding<Date?>) {
        hit.wrappedValue = Date()
        viewModel.strikeMedallion(frequency: frequency, then: route)
    }

    /// Rope, knot and gold bowl measured from the hang's pivot at (0, 0).
    private func medallion(
        title: String,
        fontSize: CGFloat,
        size: CGFloat,
        ropeHeight: CGFloat,
        knotTop: CGFloat,
        top: CGFloat,
        action: @escaping () -> Void
    ) -> some View {
        let holeY = size * 0.055
        return ZStack(alignment: .topLeading) {
            RopeStrand()
                .frame(width: 12, height: ropeHeight)
                .offset(x: -6)

            MedallionBowl(title: title, fontSize: fontSize, size: size, holeY: holeY, action: action)
                .offset(x: -size / 2, y: top)

            Capsule()
                .fill(Color(hex: 0xA3231B))
                .overlay(Capsule().stroke(.black.opacity(0.25), lineWidth: 1))
                .shadow(color: .black.opacity(0.55), radius: 2, y: 2)
                .frame(width: 19, height: 15)
                .offset(x: -9.5, y: knotTop)
        }
    }

}

/// A braided red rope segment.
private struct RopeStrand: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(
                LinearGradient(
                    colors: [Color(hex: 0x6E1510), Color(hex: 0xC03A2E), Color(hex: 0x6E1510)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .overlay {
                Canvas { ctx, size in
                    var y: CGFloat = -size.width
                    while y < size.height {
                        var p = Path()
                        p.move(to: CGPoint(x: 0, y: y + size.width))
                        p.addLine(to: CGPoint(x: size.width, y: y))
                        ctx.stroke(p, with: .color(.black.opacity(0.22)), lineWidth: 1.2)
                        y += 5
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .shadow(color: .black.opacity(0.45), radius: 3, x: 3)
    }
}

/// The gold bowl with its threaded hole, label and ripple.
private struct MedallionBowl: View {
    @Environment(\.palette) private var palette
    let title: String
    let fontSize: CGFloat
    let size: CGFloat
    let holeY: CGFloat
    let action: () -> Void

    @State private var ripples: [UUID] = []

    var body: some View {
        Button {
            let id = UUID()
            ripples.append(id)
            action()
            Task {
                try? await Task.sleep(for: .seconds(1))
                ripples.removeAll { $0 == id }
            }
        } label: {
            ZStack {
                Image("TaalMedallion")
                    .resizable()
                    .scaledToFit()

                Text(title)
                    .font(.system(size: fontSize, weight: .semibold, design: .serif))
                    .foregroundStyle(Color(hex: 0x4A0F0A))
                    .shadow(color: Color(r: 255, g: 225, b: 170, a: 0.35), radius: 0, y: 1)
                    .multilineTextAlignment(.center)
                    .lineSpacing(0)

                ForEach(ripples, id: \.self) { _ in
                    Ripple(color: palette.acc)
                }

                // Rope passing through the hole.
                VStack(spacing: 0) {
                    RopeStrand()
                        .frame(width: 12, height: holeY + 14)
                        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 6, bottomTrailingRadius: 6))
                    Spacer(minLength: 0)
                }
                .offset(y: -4)
                .frame(width: size, height: size, alignment: .top)
            }
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.5), radius: 12, y: 16)
            .shadow(color: Color(r: 240, g: 170, b: 60, a: 0.22), radius: 22)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title.replacingOccurrences(of: "\n", with: " "))
    }
}

private struct Ripple: View {
    let color: Color
    @State private var expanded = false

    var body: some View {
        Circle()
            .stroke(color, lineWidth: 2)
            .scaleEffect(expanded ? 1.6 : 1)
            .opacity(expanded ? 0 : 1)
            .allowsHitTesting(false)
            .onAppear {
                withAnimation(.easeOut(duration: 1)) { expanded = true }
            }
    }
}

/// Content that hangs from a pivot at its origin and rocks gently; a tap
/// rings it with a quick decaying swing (`@keyframes sw` / `hit`).
struct SwingingHang<Content: View>: View {
    let period: Double
    /// Negative CSS animation delay, in seconds.
    let delay: Double
    let hitDate: Date?
    @ViewBuilder var content: () -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            Color.clear
                .frame(width: 0, height: 0)
                .overlay(alignment: .topLeading) { content() }
                .rotationEffect(.degrees(reduceMotion ? 0 : angle(at: timeline.date)), anchor: .topLeading)
        }
    }

    private func angle(at date: Date) -> Double {
        if let hitDate {
            let t = date.timeIntervalSince(hitDate) / 0.9
            if t < 1 { return Self.hitAngle(t) }
        }
        let u = (date.timeIntervalSinceReferenceDate + delay) / period
        return -1.6 * cos(2 * .pi * u)
    }

    private static func hitAngle(_ t: Double) -> Double {
        let keys: [(Double, Double)] = [(0, 0), (0.2, -8), (0.45, 6), (0.7, -3), (1, 0)]
        for i in 1..<keys.count where t <= keys[i].0 {
            let (t0, a0) = keys[i - 1]
            let (t1, a1) = keys[i]
            let u = (t - t0) / (t1 - t0)
            let eased = 1 - pow(1 - u, 2)
            return a0 + (a1 - a0) * eased
        }
        return 0
    }
}
