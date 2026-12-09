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
                .overlay {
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
                    .allowsHitTesting(false)
                }
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Bar
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back to Home") {
                        viewModel.back()
                    }
                    Spacer()
                    GlassIconButton(icon: .info, accessibilityLabel: "About mudras") {
                        viewModel.showInfo()
                    }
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

                // Split Semicircles Stage (380x380 design coordinate system, scaled to fit)
                GeometryReader { geo in
                    let stageDimension: CGFloat = 380
                    let availableW = max(240, geo.size.width - 22)
                    let availableH = max(240, geo.size.height - 16)
                    let fitScale = min(1.0, min(availableW / stageDimension, availableH / stageDimension))

                    VStack(spacing: 0) {
                        semicircleButton(isTop: true)

                        centerSeam(width: stageDimension)
                            .frame(height: 24)
                            .zIndex(3)

                        semicircleButton(isTop: false)
                    }
                    .frame(width: stageDimension, height: stageDimension)
                    .scaleEffect(fitScale, anchor: .center)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
                }

                Spacer(minLength: 74)
            }

            // Mode toggle dock
            ModeToggleDock(mode: viewModel.mode) {
                viewModel.toggleMode()
            }
            .zIndex(6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    // MARK: - Semicircle

    private func semicircleButton(isTop: Bool) -> some View {
        let index = isTop ? 0 : 1
        let family = viewModel.families[min(index, viewModel.families.count - 1)]
        let width: CGFloat = 380
        let height: CGFloat = 178

        return Button {
            viewModel.openFamily(index)
        } label: {
            ZStack {
                // Inner radial / bronze disc (r=164 inside r=190 outer ring band)
                OrbFill(
                    center: UnitPoint(x: 0.5, y: isTop ? 0.11 : -1.02),
                    end: 0.95,
                    extent: .ellipse(1.0, 1.0),
                    bronzeInPractice: true
                )
                .frame(width: width, height: height)
                .clipShape(InnerDiscClip(isTop: isTop, width: width, height: height, radius: 164, gap: 12))
                .shadow(color: Color.black.opacity(0.55), radius: 22, y: 12)

                // Outer solid arc, dotted arc, and 19 lotus petals sitting outside r=164
                semiCircleOrnament(isTop: isTop, width: width, height: height)

                // Content stack inside the filled disc: hand above the name.
                if isTop {
                    VStack(spacing: 2) {
                        familyHand("AsamyuktaHand", height: 68)
                            .padding(.bottom, 2)
                        familyText(family)
                    }
                    .offset(y: 12)
                } else {
                    // Samyukta sits 8pt below the seam (`.semi.bot .sct{top:8px}`).
                    VStack(spacing: 0) {
                        familyHand("SamyuktaHand", height: 58)
                            .padding(.bottom, 2)
                        familyText(family)
                    }
                    .padding(.top, 8)
                    .frame(width: width, height: height, alignment: .top)
                }
            }
            .frame(width: width, height: height)
            .contentShape(OuterRingHitShape(isTop: isTop))
        }
        .buttonStyle(PressScaleStyle(scale: 0.975))
    }

    private func familyHand(_ imageName: String, height: CGFloat) -> some View {
        Image(imageName)
            .resizable()
            .scaledToFit()
            .frame(height: height)
            .shadow(color: Color.black.opacity(0.45), radius: 6, y: 3)
    }

    private func familyText(_ family: MudraFamily) -> some View {
        VStack(spacing: 2) {
            Text(family.key)
                .cssFont(28, .light, tracking: -0.01)
                .foregroundStyle(.white)

            Text(family.caption.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.6)
                .foregroundStyle(palette.acc)
        }
    }

    private func semiCircleOrnament(isTop: Bool, width: CGFloat, height: CGFloat) -> some View {
        Canvas { ctx, size in
            let cx = size.width / 2
            let gap: CGFloat = 12
            let outerR: CGFloat = 190
            let cy = isTop ? outerR : -gap
            let rf: CGFloat = 164
            let a0Deg = asin(gap / outerR) * 180.0 / .pi + 3.0

            func arcPath(radius r: CGFloat) -> Path {
                let x = sqrt(max(0, r * r - gap * gap))
                let y: CGFloat = isTop ? height : 0
                var p = Path()
                p.move(to: CGPoint(x: cx - x, y: y))
                p.addArc(
                    center: CGPoint(x: cx, y: cy),
                    radius: r,
                    startAngle: .degrees(isTop ? (180 + a0Deg) : (180 - a0Deg)),
                    endAngle: .degrees(isTop ? (360 - a0Deg) : a0Deg),
                    clockwise: !isTop
                )
                return p
            }

            // Solid rim right outside the filled disc
            ctx.stroke(
                arcPath(radius: rf - 0.8),
                with: .color(palette.acc.opacity(0.8)),
                style: StrokeStyle(lineWidth: 1.6, lineCap: .round)
            )

            // Dotted outer ring
            ctx.stroke(
                arcPath(radius: rf + 5.5),
                with: .color(palette.acc.opacity(0.5)),
                style: StrokeStyle(lineWidth: 2.4, lineCap: .round, dash: [0.1, 7.5])
            )

            // 19 lotus petals radiating around the outer ring
            let petalCount = 19
            var petalBase = Path()
            petalBase.move(to: CGPoint(x: -7, y: 0))
            petalBase.addQuadCurve(to: CGPoint(x: 0, y: -15), control: CGPoint(x: -7, y: -9))
            petalBase.addQuadCurve(to: CGPoint(x: 7, y: 0), control: CGPoint(x: 7, y: -9))

            for k in 0..<petalCount {
                let baseDeg = isTop ? 180.0 : 0.0
                let deg = baseDeg + a0Deg + Double(k) * (180.0 - 2.0 * a0Deg) / Double(petalCount - 1)
                let rad = deg * .pi / 180.0
                let px = cx + 174.0 * cos(rad)
                let py = cy + 174.0 * sin(rad)
                let rot = (deg + 90.0) * .pi / 180.0
                let transform = CGAffineTransform(translationX: px, y: py).rotated(by: rot)
                let transformed = petalBase.applying(transform)
                ctx.fill(transformed, with: .color(palette.acc.opacity(0.14)))
                ctx.stroke(
                    transformed,
                    with: .color(palette.acc.opacity(0.85)),
                    style: StrokeStyle(lineWidth: 1.1, lineCap: .round)
                )
            }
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

/// Semicircle clip shape for the inner glowing disc (`r = 164`) inside the `380x178` half.
private struct InnerDiscClip: Shape {
    let isTop: Bool
    let width: CGFloat
    let height: CGFloat
    let radius: CGFloat
    let gap: CGFloat

    func path(in rect: CGRect) -> Path {
        let cx = width / 2
        let cy = isTop ? height + gap : -gap
        var p = Path()
        p.addEllipse(in: CGRect(x: cx - radius, y: cy - radius, width: radius * 2, height: radius * 2))
        return p.intersection(Path(CGRect(x: 0, y: 0, width: width, height: height)))
    }
}

/// Outer semicircular hit area (`r = 190`).
private struct OuterRingHitShape: Shape {
    let isTop: Bool

    func path(in rect: CGRect) -> Path {
        let r = rect.width / 2
        let cy = isTop ? rect.height + 12 : -12
        var p = Path()
        p.addEllipse(in: CGRect(x: rect.midX - r, y: cy - r, width: r * 2, height: r * 2))
        return p.intersection(Path(rect))
    }
}
