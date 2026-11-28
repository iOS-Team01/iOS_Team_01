//
//  AdavuVariationsView.swift
//  Natyarambha
//

import SwiftUI

struct AdavuVariationsView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: AdavuFlowViewModel

    @State private var selectedIndex: Int? = 0
    @State private var beatTick: Int = 0

    private var activeIndex: Int { selectedIndex ?? 0 }

    var body: some View {
        let isLearn = viewModel.isLearn
        let adavu = viewModel.currentAdavu
        let variations = adavu.variations
        let count = variations.count

        ZStack(alignment: .top) {
            palette.bg
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Nav bar
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back to Adavus") {
                        viewModel.back()
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 10)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        // Title header
                        VStack(alignment: .leading, spacing: 2) {
                            EyebrowText(text: "Adavu \(viewModel.current + 1) of \(viewModel.adavus.count)", color: palette.acc)
                            Text(adavu.name)
                                .cssFont(44, .light, tracking: -0.02)
                                .foregroundStyle(.white)
                                .padding(.top, 2)
                            Text("\(NumberWords.word(count)) ways to dance it. Swipe, then tap one to \(isLearn ? "learn" : "record").")
                                .font(.system(size: 17))
                                .foregroundStyle(palette.tx2)
                                .cssLineHeight(1.35, fontSize: 17)
                                .padding(.top, 2)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 6)

                        // 3D Carousel
                        carousel(variations: variations, adavuIndex: viewModel.current)
                            .padding(.top, 10)

                        // Page indicator dots
                        HStack(spacing: 7) {
                            ForEach(0..<count, id: \.self) { i in
                                Capsule()
                                    .fill(i == activeIndex ? palette.acc : Color.white.opacity(0.28))
                                    .frame(width: i == activeIndex ? 22 : 7, height: 7)
                                    .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.3), value: activeIndex)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)

                        // Caption below carousel
                        if variations.indices.contains(activeIndex) {
                            let v = variations[activeIndex]
                            VStack(spacing: 4) {
                                Text(v.name)
                                    .cssFont(22, .semibold)
                                    .foregroundStyle(.white)
                                Text(v.description)
                                    .font(.system(size: 16))
                                    .foregroundStyle(palette.tx2)
                                    .cssLineHeight(1.35, fontSize: 16)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 32)
                            .padding(.top, 14)
                            .id(activeIndex)
                            .transition(.opacity.animation(.easeInOut(duration: 0.18)))
                        }

                        Spacer(minLength: 110)
                    }
                }
            }

            // Bottom bar
            VStack {
                Spacer()
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: palette.bg, location: 0.55)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 110)
                .overlay(alignment: .bottom) {
                    PrimaryButton(isLearn ? "Learn this variation" : "Record this variation") {
                        viewModel.openVariation(activeIndex)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
        }
        .onAppear {
            selectedIndex = 0
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled else { break }
                beatTick += 1
            }
        }
    }

    // MARK: - Carousel

    private func carousel(variations: [AdavuVariation], adavuIndex: Int) -> some View {
        GeometryReader { geo in
            let cardWidth: CGFloat = min(252, geo.size.width * 0.65)
            let sideInset = max(16, (geo.size.width - cardWidth) / 2)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(variations.indices, id: \.self) { k in
                        variationCard(variations[k], index: k, adavuIndex: adavuIndex, cardWidth: cardWidth)
                            .id(k)
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, sideInset)
                .padding(.vertical, 12)
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $selectedIndex)
        }
        .frame(height: 396)
    }

    private func variationCard(_ v: AdavuVariation, index: Int, adavuIndex: Int, cardWidth: CGFloat) -> some View {
        let isSelected = index == activeIndex

        return Button {
            if isSelected {
                viewModel.openVariation(index)
            } else {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                    selectedIndex = index
                }
            }
        } label: {
            ZStack(alignment: .topTrailing) {
                // Background
                RoundedRectangle(cornerRadius: 32)
                    .fill(Color.clear)
                    .overlay(
                        OrbFill(center: UnitPoint(x: 0.5, y: 0), end: 0.82, extent: .ellipse(1.2, 0.9), bronzeInPractice: true)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 32))
                    .overlay(
                        RoundedRectangle(cornerRadius: 32)
                            .stroke(palette.line, lineWidth: 1)
                    )

                // Giant faint number in top-right
                Text("\(index + 1)")
                    .font(.system(size: 150, weight: .ultraLight))
                    .foregroundStyle(Color.white.opacity(0.07))
                    .offset(x: 4, y: -24)
                    .allowsHitTesting(false)

                // Card content
                VStack(alignment: .center, spacing: 0) {
                    // Top header: chip and adavu name
                    HStack {
                        Text("VAR \(index + 1)")
                            .font(.system(size: 12, weight: .semibold))
                            .tracking(0.96)
                            .foregroundStyle(palette.acc)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(palette.chipFill, in: RoundedRectangle(cornerRadius: 12))

                        Spacer()

                        Text(viewModel.currentAdavu.name)
                            .font(.system(size: 12))
                            .foregroundStyle(palette.tx2)
                    }
                    .padding(.top, 18)
                    .padding(.horizontal, 18)

                    Spacer(minLength: 4)

                    // Figure
                    DancerFigureView(adavu: adavuIndex, pose: index, lineWidth: 3.4, height: 140)

                    Spacer(minLength: 4)

                    // Bottom info
                    VStack(spacing: 4) {
                        Text("VARIATION \(index + 1)")
                            .font(.system(size: 12, weight: .medium))
                            .tracking(1.4)
                            .foregroundStyle(palette.acc)

                        Text(v.name)
                            .font(.system(size: 24, weight: .semibold))
                            .tracking(-0.2)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .lineLimit(1)

                        Text(viewModel.currentAdavu.bols)
                            .font(.system(size: 15))
                            .italic()
                            .foregroundStyle(palette.tx2)

                        // 4 beat dots
                        HStack(spacing: 8) {
                            ForEach(0..<4, id: \.self) { b in
                                Circle()
                                    .fill(isSelected && (beatTick % 4 == b) ? palette.acc : palette.line)
                                    .frame(width: 8, height: 8)
                                    .scaleEffect(isSelected && (beatTick % 4 == b) ? 1.6 : 1.0)
                                    .animation(.easeOut(duration: 0.22), value: beatTick)
                            }
                        }
                        .padding(.top, 10)
                    }
                    .padding(.bottom, 18)
                    .padding(.horizontal, 14)
                }
            }
            .frame(width: cardWidth, height: 372)
            .shadow(
                color: isSelected ? Color.black.opacity(0.55) : Color.black.opacity(0.2),
                radius: isSelected ? 25 : 10,
                y: isSelected ? 22 : 6
            )
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 32)
                        .stroke(palette.line, lineWidth: 1.5)
                        .shadow(color: palette.line, radius: 10)
                }
            }
        }
        .buttonStyle(.plain)
        .scaleEffect(isSelected ? 1.0 : 0.88)
        .opacity(isSelected ? 1.0 : 0.6)
        .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.35), value: isSelected)
    }
}
