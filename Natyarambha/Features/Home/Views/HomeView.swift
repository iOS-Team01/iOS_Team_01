//
//  HomeView.swift
//  Natyarambha
//
//  "Your journey": four bells hanging on a braided rope. Drag vertically to
//  move along the rope, tap a bell to focus it, tap again or Start to open.
//

import SwiftUI

struct HomeView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: HomeViewModel
    let bellCount: Int
    var profileProgress: Double = 0
    let onProfile: () -> Void

    @State private var startWidth: CGFloat = 0

    var body: some View {
        ZStack {
            palette.bg
                .ignoresSafeArea()

            GeometryReader { geo in
                let scale = min(geo.size.width / 402.0, geo.size.height / 874.0)
                let offsetX = (geo.size.width - 402.0 * scale) / 2.0
                let offsetY = (geo.size.height - 874.0 * scale) / 2.0

                ZStack(alignment: .topLeading) {
                    glow
                    backgroundArcs
                    bigNumber

                    RopeView(position: viewModel.position, rope: viewModel.rope)
                        .frame(width: 402, height: 874)

                    titleBlock

                    ForEach(viewModel.sections.indices, id: \.self) { index in
                        bell(index)
                    }

                    startButton
                }
                .frame(width: 402, height: 874)
                .scaleEffect(scale, anchor: .topLeading)
                .offset(x: offsetX, y: offsetY)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            viewModel.dragChanged(
                                translationY: value.translation.height / scale,
                                startY: (value.startLocation.y - offsetY) / scale
                            )
                        }
                        .onEnded { value in
                            let stagePoint = CGPoint(
                                x: (value.location.x - offsetX) / scale,
                                y: (value.location.y - offsetY) / scale
                            )
                            viewModel.dragEnded(at: stagePoint)
                        }
                )
            }
            .ignoresSafeArea()

            // Safe-area chrome overlays
            VStack {
                HomeTopBar(bellCount: bellCount, profileProgress: profileProgress, onProfile: onProfile)
                Spacer()
                scrollHint
            }
        }
    }

    // MARK: Background

    private var glow: some View {
        let f = viewModel.focusLayout
        let inner = palette.usesBronze ? Color(r: 194, g: 133, b: 53, a: 0.3) : Color(r: 217, g: 164, b: 65, a: 0.34)
        let stops: [Gradient.Stop] = palette.usesBronze
            ? [.init(color: inner, location: 0), .init(color: .clear, location: 1)]
            : [.init(color: inner, location: 0), .init(color: Color(r: 217, g: 164, b: 65, a: 0.1), location: 0.55), .init(color: .clear, location: 1)]
        return CSSRadialGradient(stops: stops, center: .center, extent: .closestSide)
            .frame(width: 420, height: 420)
            .position(x: f.anchor.x, y: f.anchor.y + f.height * 0.5)
            .opacity(viewModel.glowOpacity)
    }

    private var backgroundArcs: some View {
        Canvas { ctx, _ in
            let stroke = Color(r: 232, g: 189, b: 126, a: 0.1)
            for (cx, cy, r) in [(150.0, 560.0, 190.0), (330, 470, 330), (410, 110, 300)] {
                ctx.stroke(.circle(cx, cy, r), with: .color(stroke), lineWidth: 1)
            }
        }
        .frame(width: 402, height: 874)
        .allowsHitTesting(false)
    }

    private var bigNumber: some View {
        Text(String(format: "%02d", viewModel.displayedSection + 1))
            .cssFont(205, .thin, tracking: -0.04)
            .foregroundStyle(Color.white.opacity(0.055))
            .fixedSize()
            // CSS line-height: 1 trims ~20pt of the font's natural line box.
            .offset(x: 24, y: 270 - 205 * 0.0965)
            .opacity(viewModel.isTitleVisible ? 1 : 0)
            .allowsHitTesting(false)
    }

    // MARK: Title

    private var titleBlock: some View {
        let section = viewModel.sections[viewModel.displayedSection]
        return VStack(alignment: .leading, spacing: 0) {
            EyebrowText(text: "Your journey", color: Color(hex: 0xD9A441))
            VStack(alignment: .leading, spacing: 2) {
                Text(section.title)
                    .cssFont(56, .light, tracking: -0.02)
                    .foregroundStyle(.white)
                    .padding(.top, 4)
                Text(section.subtitle)
                    .font(.system(size: 22))
                    .foregroundStyle(palette.tx2)
            }
            .opacity(viewModel.isTitleVisible ? 1 : 0)
            .offset(y: viewModel.isTitleVisible ? 0 : 6)

            HStack(spacing: 8) {
                ForEach(viewModel.sections.indices, id: \.self) { i in
                    let on = i == viewModel.displayedSection
                    RoundedRectangle(cornerRadius: 2)
                        .fill(on ? Color(hex: 0xE8BD7E) : Color.white.opacity(0.26))
                        .frame(width: on ? 34 : 26, height: 4)
                        .animation(.easeInOut(duration: 0.3), value: viewModel.displayedSection)
                }
            }
            .padding(.top, 16)
        }
        .frame(width: 288, alignment: .leading)
        .offset(x: 24, y: 132)
        .allowsHitTesting(false)
    }

    // MARK: Bells

    private func bell(_ index: Int) -> some View {
        let l = viewModel.layout(for: index)
        let frame = l.imageFrame
        return ZStack(alignment: .topLeading) {
            BellImage()
                .frame(width: l.width, height: l.height)
                .rotationEffect(.degrees(viewModel.swing[index]), anchor: UnitPoint(x: 0.5, y: 0.09))
                .shadow(color: .black.opacity(0.5), radius: 5, y: 6)
                .position(x: frame.midX, y: frame.midY)

            bellLabel(index, layout: l)
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .opacity(l.opacity)
        .allowsHitTesting(false)
    }

    private func bellLabel(_ index: Int, layout l: BellLayout) -> some View {
        let text = VStack(alignment: l.labelOnLeft ? .trailing : .leading, spacing: 0) {
            Text(String(format: "%02d", index + 1))
                .cssFont(17, .bold)
                .foregroundStyle(palette.acc)
            Text(viewModel.sections[index].title)
                .cssFont(17, .medium)
                .foregroundStyle(Color.white.opacity(0.82))
                .shadow(color: .black.opacity(0.7), radius: 3, y: 1)
        }
        .multilineTextAlignment(l.labelOnLeft ? .trailing : .leading)

        let content = HStack(spacing: 8) {
            if l.labelOnLeft {
                text
                LabelLeader()
            } else {
                LabelLeader()
                text
            }
        }
        .fixedSize()

        return Color.clear
            .frame(width: 0, height: 0)
            .overlay(alignment: l.labelOnLeft ? .trailing : .leading) { content }
            .position(l.labelAnchor)
            .opacity(l.labelOpacity)
    }

    // MARK: Start

    private var startButton: some View {
        let f = viewModel.focusLayout
        let show = viewModel.isSettled && viewModel.glowOpacity > 0.98
        let right = f.anchor.x - f.width / 2 - 24
        let left = max(14, right - startWidth)
        return Button {
            viewModel.openFocused()
        } label: {
            HStack(spacing: 9) {
                AppIcon(kind: .playTriangleLarge, size: 15, color: Color(hex: 0xD9A441))
                Text("Start")
                    .cssFont(17, .semibold)
                    .foregroundStyle(Color(hex: 0xD9A441))
            }
            .padding(.horizontal, 16)
            .frame(height: 44)
            .background(
                Capsule()
                    .fill(Color.black.opacity(0.2))
                    .overlay(Capsule().stroke(Color(r: 217, g: 164, b: 65, a: 0.55), lineWidth: 1))
            )
            .fixedSize()
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { startWidth = $0 }
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel("Start \(viewModel.sections[viewModel.focusIndex.clamped(to: 0...3)].title)")
        .position(x: left + startWidth / 2, y: f.anchor.y + f.height * 0.62)
        .opacity(show ? 1 : 0)
        .animation(show ? .easeOut(duration: 0.15) : nil, value: show)
        .allowsHitTesting(show)
    }

    private var scrollHint: some View {
        VStack(spacing: 2) {
            AppIcon(kind: .scroll, size: 18, color: palette.tx2)
            Text("Scroll")
                .font(.system(size: 13))
                .foregroundStyle(palette.tx2)
        }
        .padding(.bottom, 12)
        .allowsHitTesting(false)
    }
}

/// The short gold leader line with dot ends next to each bell label.
private struct LabelLeader: View {
    var body: some View {
        ZStack {
            Rectangle()
                .fill(Color(r: 232, g: 189, b: 126, a: 0.4))
                .frame(width: 34, height: 1)
            HStack {
                Circle().fill(Color(hex: 0xC9A15F)).frame(width: 5, height: 5)
                Spacer(minLength: 0)
                Circle().fill(Color(hex: 0xC9A15F)).frame(width: 5, height: 5)
            }
            .frame(width: 38)
        }
        .frame(width: 34, height: 5)
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
