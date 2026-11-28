//
//  MudraLandingView.swift
//  Natyarambha
//

import SwiftUI

struct MudraLandingView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: MudraFlowViewModel

    var body: some View {
        let isLearn = viewModel.isLearn

        ZStack(alignment: .top) {
            palette.bg
                .ignoresSafeArea()

            // Subtle background radial glows
            VStack {
                Spacer()
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [palette.c1.opacity(0.35), .clear],
                                center: .center,
                                startRadius: 0,
                                endRadius: 230
                            )
                        )
                        .frame(width: 460, height: 460)
                        .offset(y: -95)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [palette.c1.opacity(0.35), .clear],
                                center: .center,
                                startRadius: 0,
                                endRadius: 230
                            )
                        )
                        .frame(width: 460, height: 460)
                        .offset(y: 95)
                }
                Spacer()
            }
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                // Top Bar
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back to Home") {
                        viewModel.back()
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                // Title block
                VStack(alignment: .leading, spacing: 0) {
                    EyebrowText(text: isLearn ? "Explore" : "Practice", color: palette.acc)
                    Text("Mudras")
                        .cssFont(44, .light, tracking: -0.02)
                        .foregroundStyle(.white)
                        .padding(.top, 2)
                    Text("The language of expression")
                        .font(.system(size: 17))
                        .foregroundStyle(palette.tx2)
                        .cssLineHeight(1.35, fontSize: 17)
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 14)

                Spacer(minLength: 8)

                // Split Semicircles Stage
                GeometryReader { geo in
                    let semiWidth = min(380, max(260, geo.size.width - 22))
                    let semiHeight = semiWidth * (178.0 / 380.0)
                    let maxTotalHeight = max(280, geo.size.height - 16)
                    let stageHeight = semiHeight * 2 + 22 + 22
                    let fitScale = min(1.0, maxTotalHeight / stageHeight)

                    VStack(spacing: 11) {
                        // Semicircle 1: Asamyukta (top)
                        semicircleButton(isTop: true, width: semiWidth, height: semiHeight)

                        // Center seam ornament
                        centerSeam(width: semiWidth)
                            .zIndex(3)

                        // Semicircle 2: Samyukta (bottom)
                        semicircleButton(isTop: false, width: semiWidth, height: semiHeight)
                    }
                    .scaleEffect(fitScale)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                Spacer(minLength: 76)
            }

            // Mode toggle dock
            ModeToggleDock(mode: viewModel.mode) {
                viewModel.toggleMode()
            }
            .zIndex(6)
        }
    }

    // MARK: - Semicircle

    private func semicircleButton(isTop: Bool, width: CGFloat, height: CGFloat) -> some View {
        let index = isTop ? 0 : 1
        let family = viewModel.families[min(index, viewModel.families.count - 1)]

        return Button {
            viewModel.openFamily(index)
        } label: {
            ZStack {
                // Background shape
                RoundedRectangle(cornerRadius: width / 2)
                    .fill(Color.clear)
                    .overlay(
                        OrbFill(
                            center: UnitPoint(x: 0.5, y: isTop ? 0.15 : 0.85),
                            end: 0.85,
                            extent: .ellipse(1.0, 1.0),
                            bronzeInPractice: true
                        )
                    )
                    .clipShape(
                        SemiCircleShape(isTop: isTop)
                    )
                    .overlay(
                        SemiCircleShape(isTop: isTop)
                            .stroke(palette.line, lineWidth: 1)
                    )

                // Big faint count number in background
                Text("\(family.mudras.count)")
                    .font(.system(size: 130 * (width / 380.0), weight: .ultraLight))
                    .foregroundStyle(Color.white.opacity(0.06))
                    .offset(y: isTop ? 10 : -10)
                    .allowsHitTesting(false)

                // Decorative arc & petals
                semiCircleOrnament(isTop: isTop, width: width, height: height)

                // Content stack
                VStack(spacing: 2) {
                    HandGlyphView(
                        code: isTop ? "22200" : "21111",
                        pair: !isTop,
                        color: palette.acc,
                        lineWidth: 2.2,
                        height: (isTop ? 62 : 58) * (width / 380.0)
                    )

                    Text(family.key)
                        .cssFont(28, .light, tracking: -0.01)
                        .foregroundStyle(.white)

                    Text(family.caption.uppercased())
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.6)
                        .foregroundStyle(palette.acc)
                }
                .offset(y: isTop ? -6 : 6)
            }
            .frame(width: width, height: height)
            .shadow(color: Color.black.opacity(0.45), radius: 18, y: 12)
        }
        .buttonStyle(PressScaleStyle(scale: 0.975))
    }

    private func semiCircleOrnament(isTop: Bool, width: CGFloat, height: CGFloat) -> some View {
        Canvas { ctx, size in
            let cx = size.width / 2
            let cy = isTop ? size.height + 12 : -12
            let r: CGFloat = 164 * (width / 380.0)

            // Arc line
            var p = Path()
            let a1: Angle = isTop ? .degrees(180) : .degrees(0)
            let a2: Angle = isTop ? .degrees(360) : .degrees(180)
            p.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: a1, endAngle: a2, clockwise: !isTop)
            ctx.stroke(p, with: .color(palette.acc.opacity(0.6)), lineWidth: 1.5)

            // Dotted arc
            var pDot = Path()
            pDot.addArc(center: CGPoint(x: cx, y: cy), radius: r + 5, startAngle: a1, endAngle: a2, clockwise: !isTop)
            ctx.stroke(pDot, with: .color(palette.acc.opacity(0.4)), style: StrokeStyle(lineWidth: 1.5, dash: [1, 7]))
        }
        .frame(width: width, height: height)
        .allowsHitTesting(false)
    }

    // MARK: - Center Seam

    private func centerSeam(width: CGFloat) -> some View {
        let lineW = max(60, (width - 100) / 2)
        return ZStack {
            // Left dotted line
            HStack {
                Rectangle()
                    .fill(Color.clear)
                    .frame(width: lineW, height: 1.5)
                    .overlay(
                        Rectangle()
                            .stroke(palette.line, style: StrokeStyle(lineWidth: 1.5, dash: [2, 4]))
                    )
                Spacer()
            }
            .padding(.leading, 34)

            // Right dotted line
            HStack {
                Spacer()
                Rectangle()
                    .fill(Color.clear)
                    .frame(width: lineW, height: 1.5)
                    .overlay(
                        Rectangle()
                            .stroke(palette.line, style: StrokeStyle(lineWidth: 1.5, dash: [2, 4]))
                    )
            }
            .padding(.trailing, 34)

            // Center lotus
            LotusOrnament(color: palette.acc)
                .frame(width: 30, height: 22)

            // Left and right diamond accents
            HStack {
                Rectangle()
                    .fill(palette.acc)
                    .frame(width: 8, height: 8)
                    .rotationEffect(.degrees(45))
                    .shadow(color: palette.acc.opacity(0.55), radius: 5)
                    .padding(.leading, 12)

                Spacer()

                Rectangle()
                    .fill(palette.acc)
                    .frame(width: 8, height: 8)
                    .rotationEffect(.degrees(45))
                    .shadow(color: palette.acc.opacity(0.55), radius: 5)
                    .padding(.trailing, 12)
            }
        }
        .frame(width: width, height: 22)
        .allowsHitTesting(false)
    }
}

/// Semicircle clip shape
private struct SemiCircleShape: Shape {
    let isTop: Bool

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = rect.width / 2
        if isTop {
            p.move(to: CGPoint(x: 0, y: rect.height))
            p.addArc(center: CGPoint(x: rect.midX, y: rect.height), radius: r, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            p.closeSubpath()
        } else {
            p.move(to: CGPoint(x: 0, y: 0))
            p.addArc(center: CGPoint(x: rect.midX, y: 0), radius: r, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true)
            p.closeSubpath()
        }
        return p
    }
}
