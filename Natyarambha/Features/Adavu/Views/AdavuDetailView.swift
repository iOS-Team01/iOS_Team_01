//
//  AdavuDetailView.swift
//  Natyarambha
//

import SwiftUI

struct AdavuDetailView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: AdavuFlowViewModel

    @State private var speedIndex: Int = 0
    @State private var currentStep: Int? = 0
    @State private var bobbingUp: Bool = false

    private var activeStep: Int { currentStep ?? 0 }

    private var speedDurationMs: Int {
        switch speedIndex {
        case 0: return 700
        case 1: return 1400
        default: return 2100
        }
    }

    var body: some View {
        let adavu = viewModel.currentAdavu
        let variation = viewModel.currentVariation
        let stepCount = AdavuStep.count(forAdavu: viewModel.current)
        let attemptsCount = viewModel.currentAttempts.count

        ZStack(alignment: .top) {
            palette.bg
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Nav bar
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back to Variations") {
                        viewModel.back()
                    }
                    Spacer()
                    Button {
                        viewModel.showVideo()
                    } label: {
                        HStack(spacing: 8) {
                            AppIcon(kind: .videoCamera, size: 20, color: palette.acc)
                            Text("Watch video")
                                .cssFont(15, .semibold)
                                .foregroundStyle(palette.acc)
                        }
                        .padding(.leading, 14)
                        .padding(.trailing, 16)
                        .frame(height: 44)
                        .background(GlassBackground(shape: Capsule()))
                    }
                    .buttonStyle(PressScaleStyle())
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 10)

                // Scrollable content
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        // Title header
                        VStack(alignment: .leading, spacing: 2) {
                            EyebrowText(
                                text: "\(adavu.name) · Variation \(viewModel.variation + 1) of \(adavu.variations.count)",
                                color: palette.acc
                            )
                            Text(variation.name)
                                .cssFont(44, .light, tracking: -0.02)
                                .foregroundStyle(.white)
                                .padding(.top, 2)
                            Text("Swipe through the steps, then try it yourself.")
                                .font(.system(size: 17))
                                .foregroundStyle(palette.tx2)
                                .cssLineHeight(1.35, fontSize: 17)
                                .padding(.top, 2)
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 4)

                        // Speed Segmented Control
                        SpeedSegmentedControl(
                            options: ["Normal", "Slow", "Slower"],
                            selection: $speedIndex
                        )
                        .padding(.horizontal, 16)
                        .padding(.top, 18)

                        // Step Carousel
                        stepCarousel(stepCount: stepCount)
                            .padding(.top, 18)

                        // Dots
                        HStack(spacing: 7) {
                            ForEach(0..<stepCount, id: \.self) { i in
                                Circle()
                                    .fill(i == activeStep ? palette.acc : Color.white.opacity(0.3))
                                    .frame(width: 7, height: 7)
                                    .animation(.easeOut(duration: 0.2), value: activeStep)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 12)

                        // About this variation
                        Text("About this variation")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(1.0)
                            .textCase(.uppercase)
                            .foregroundStyle(palette.tx2)
                            .padding(.horizontal, 16)
                            .padding(.top, 28)
                            .padding(.bottom, 8)

                        GroupedCard {
                            GroupedParagraph(text: "\(variation.description). \(adavu.description)")
                        }
                        .padding(.horizontal, 16)

                        // Go deeper
                        Text("Go deeper")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(1.0)
                            .textCase(.uppercase)
                            .foregroundStyle(palette.tx2)
                            .padding(.horizontal, 16)
                            .padding(.top, 28)
                            .padding(.bottom, 8)

                        GroupedCard {
                            Button {
                                viewModel.showVideo()
                            } label: {
                                ListRow {
                                    HStack(spacing: 12) {
                                        AppIcon(kind: .playCircle, size: 22, color: palette.acc)
                                        Text("Watch full video")
                                            .font(.system(size: 17))
                                            .foregroundStyle(.white)
                                    }
                                } trailing: {
                                    RowChevron()
                                }
                            }
                            .buttonStyle(RowPressStyle())

                            RowSeparator()

                            Button {
                                viewModel.showAttempts()
                            } label: {
                                ListRow {
                                    HStack(spacing: 12) {
                                        AppIcon(kind: .attempts, size: 22, color: palette.acc)
                                        Text("Your attempts")
                                            .font(.system(size: 17))
                                            .foregroundStyle(.white)
                                    }
                                } trailing: {
                                    HStack(spacing: 4) {
                                        Text(attemptsCount > 0 ? "\(attemptsCount) saved" : "None yet")
                                            .font(.system(size: 17))
                                            .foregroundStyle(palette.tx2)
                                        RowChevron()
                                    }
                                }
                            }
                            .buttonStyle(RowPressStyle())
                        }
                        .padding(.horizontal, 16)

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
                    PrimaryButton("Practice now") {
                        viewModel.openCamera()
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
        }
        .task(id: speedIndex) {
            let duration = Double(speedDurationMs) / 1000.0
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: duration)) {
                    bobbingUp.toggle()
                }
                try? await Task.sleep(for: .milliseconds(speedDurationMs))
            }
        }
    }

    // MARK: - Carousel

    private func stepCarousel(stepCount: Int) -> some View {
        GeometryReader { geo in
            let cardWidth = max(240, geo.size.width - 32)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 10) {
                    ForEach(0..<stepCount, id: \.self) { k in
                        stepCard(index: k, width: cardWidth)
                            .id(k)
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, 16)
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $currentStep)
        }
        .frame(height: 300)
    }

    private func stepCard(index: Int, width: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 28)
                .fill(Color.clear)
                .overlay(
                    OrbFill(center: UnitPoint(x: 0.5, y: 0.35), end: 0.88, extent: .closestSide, bronzeInPractice: true)
                )
                .clipShape(RoundedRectangle(cornerRadius: 28))
                .overlay(
                    RoundedRectangle(cornerRadius: 28)
                        .stroke(palette.line, lineWidth: 1)
                )

            if let gif = viewModel.currentVariation.steps?[safe: index] {
                // Step demonstration; Slow and Slower stretch its timing.
                AnimatedGIFView(assetName: gif, slowdown: Double(speedIndex + 1))
                    .frame(width: width, height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .overlay(
                        LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .center, endPoint: .bottom)
                            .clipShape(RoundedRectangle(cornerRadius: 28))
                    )
                    .overlay(RoundedRectangle(cornerRadius: 28).stroke(palette.line, lineWidth: 1))
            } else {
                // Placeholder tag top right
                Text("GIF placeholder")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.tx2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 9))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(12)

                // Animated dancer figure
                DancerFigureView(adavu: viewModel.current, pose: index, lineWidth: 3.4, height: 200)
                    .offset(y: bobbingUp ? -4 : 6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Bottom tag
            VStack(alignment: .leading, spacing: 2) {
                Text(AdavuStep.titles[min(index, AdavuStep.titles.count - 1)])
                    .cssFont(17, .semibold)
                    .foregroundStyle(.white)
                Text(AdavuStep.subtitles[min(index, AdavuStep.subtitles.count - 1)])
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(palette.tx2)
            }
            .padding(16)
        }
        .frame(width: width, height: 300)
    }
}

#Preview {
    let viewModel = AdavuFlowViewModel(
        adavus: DefaultAdavuRepository().adavusSync(),
        navigator: AppCoordinator(),
        progress: ProgressStore(),
        toasts: ToastCenter(),
        sheets: SheetCenter(),
        haptics: HapticService()
    )
    AdavuDetailView(viewModel: viewModel)
        .environment(ToastCenter())
        .environment(SheetCenter())
        .preferredColorScheme(.dark)
}
