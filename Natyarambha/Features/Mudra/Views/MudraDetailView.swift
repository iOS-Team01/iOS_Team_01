//
//  MudraDetailView.swift
//  Natyarambha
//

import SwiftUI
import QuartzCore

struct MudraDetailView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: MudraFlowViewModel

    @State private var dragStartPoint: CGPoint = .zero

    var body: some View {
        let mudra = viewModel.currentMudra
        let family = viewModel.currentFamily
        let readCount = viewModel.isReadSetForCurrentMudra.count

        ZStack(alignment: .top) {
            palette.bg
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Nav
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back to the globe") {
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
                            EyebrowText(
                                text: "\(family.key) · \(viewModel.selectedIndex + 1) of \(family.mudras.count)",
                                color: palette.acc
                            )
                            Text(mudra.name)
                                .cssFont(44, .light, tracking: -0.02)
                                .foregroundStyle(.white)
                                .padding(.top, 2)
                            Text(mudra.meaning)
                                .font(.system(size: 17))
                                .foregroundStyle(palette.tx2)
                                .cssLineHeight(1.35, fontSize: 17)
                                .padding(.top, 2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 24)
                        .padding(.top, 4)

                        // 3D Hand Card
                        hand3DViewer(mudra: mudra, isDoubleHand: family.isDoubleHand)
                            .padding(.horizontal, 16)
                            .padding(.top, 18)

                        // Viniyogas summary card
                        Text("Viniyogas")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(1.0)
                            .textCase(.uppercase)
                            .foregroundStyle(palette.tx2)
                            .padding(.horizontal, 16)
                            .padding(.top, 24)
                            .padding(.bottom, 8)

                        GroupedCard {
                            Button {
                                viewModel.showViniyogaList()
                            } label: {
                                ListRow {
                                    HStack(spacing: 12) {
                                        AppIcon(kind: .book, size: 22, color: palette.acc)
                                        Text("Explore all \(mudra.viniyogas.count) uses")
                                            .font(.system(size: 17))
                                            .foregroundStyle(.white)
                                    }
                                } trailing: {
                                    HStack(spacing: 6) {
                                        Text("\(readCount)/\(mudra.viniyogas.count) read")
                                            .font(.system(size: 15))
                                            .foregroundStyle(palette.tx2)
                                        RowChevron()
                                    }
                                }
                            }
                            .buttonStyle(RowPressStyle())
                        }
                        .padding(.horizontal, 16)

                        // Abhinaya Darpana Shloka (when available)
                        if !mudra.shloka.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text("Abhinaya Darpana Shloka")
                                .font(.system(size: 13, weight: .semibold))
                                .tracking(1.0)
                                .textCase(.uppercase)
                                .foregroundStyle(palette.tx2)
                                .padding(.horizontal, 16)
                                .padding(.top, 24)
                                .padding(.bottom, 8)

                            GroupedCard {
                                GroupedParagraph(
                                    text: mudra.shloka
                                        .replacingOccurrences(of: " / ", with: "\n")
                                        .trimmingCharacters(in: .whitespacesAndNewlines)
                                )
                            }
                            .padding(.horizontal, 16)
                        }

                        Spacer(minLength: 160)
                    }
                }
            }

            // Bottom bar
            VStack {
                Spacer()
                ZStack(alignment: .bottom) {
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: palette.bg, location: 0.45)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 154)
                    .allowsHitTesting(false)

                    VStack(spacing: 10) {
                        PrimaryButton(viewModel.isPracticeAvailable ? "Practice now" : "Practice coming soon") {
                            viewModel.openCamera()
                        }
                        SecondaryButton(
                            title: "View viniyogas · \(mudra.viniyogas.count)",
                            outlined: true
                        ) {
                            viewModel.showViniyogaList()
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(30))
                guard !Task.isCancelled else { break }
                viewModel.updateHandSway(time: CACurrentMediaTime())
            }
        }
    }

    // MARK: - 3D Viewer

    private func hand3DViewer(mudra: Mudra, isDoubleHand: Bool) -> some View {
        ZStack {
            // Card background
            RoundedRectangle(cornerRadius: 32)
                .fill(Color.clear)
                .overlay(
                    OrbFill(
                        center: UnitPoint(x: 0.5, y: 0.18),
                        end: 0.85,
                        extent: .ellipse(1.2, 0.9),
                        bronzeInPractice: true
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 32))
                .overlay(RoundedRectangle(cornerRadius: 32).stroke(palette.line, lineWidth: 1))
                .shadow(color: .black.opacity(0.45), radius: 25, y: 20)

            // Top controls
            HStack {
                HStack(spacing: 6) {
                    AppIcon(kind: .cube, size: 18, color: palette.acc)
                    Text("3D")
                        .cssFont(14, .semibold)
                        .foregroundStyle(palette.acc)
                }
                .padding(.horizontal, 12)
                .frame(height: 34)
                .background(GlassBackground(shape: Capsule()))

                Spacer()

                GlassIconButton(icon: .reset, size: 40, iconSize: 20, color: palette.acc, accessibilityLabel: "Reset view") {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        viewModel.resetHandRotation()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(14)

            // Centered 3D hand + shadow
            let has3DModel = MudraAssets.has3DModel(for: mudra.name)
            VStack(spacing: 10) {
                let placeholderHand = ZStack {
                    ForEach(0..<9, id: \.self) { k in
                        let depthOffset = CGFloat(k - 4) * 3.0
                        let opacity = k == 8 ? 1.0 : 0.2

                        HandGlyphView(
                            code: mudra.code,
                            pair: isDoubleHand,
                            color: palette.acc,
                            lineWidth: 2.6,
                            height: 195
                        )
                        .opacity(opacity)
                        .offset(x: depthOffset * CGFloat(sin(viewModel.handYaw * .pi / 180)),
                                y: -depthOffset * CGFloat(sin(viewModel.handPitch * .pi / 180)))
                    }
                }
                .rotation3DEffect(.degrees(viewModel.handPitch), axis: (x: 1, y: 0, z: 0))
                .rotation3DEffect(.degrees(viewModel.handYaw), axis: (x: 0, y: 1, z: 0))
                .frame(height: 240)

                if has3DModel {
                    MudraHand3DView(
                        mudraName: mudra.name,
                        yaw: viewModel.handYaw,
                        pitch: viewModel.handPitch
                    ) {
                        placeholderHand
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 250)
                } else {
                    placeholderHand
                }

                // Floor contact shadow ellipse
                Ellipse()
                    .fill(
                        RadialGradient(
                            colors: [Color.black.opacity(0.55), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 100
                        )
                    )
                    .frame(width: 200, height: 24)
            }
            .padding(.bottom, 12)

            // Bottom hint
            Text(has3DModel ? "Drag to rotate" : "Drag to rotate · 3D model placeholder")
                .font(.system(size: 13))
                .foregroundStyle(palette.tx2)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 16)
                .allowsHitTesting(false)
        }
        .frame(height: 360)
        .contentShape(Rectangle())
        .gesture(
            DragGesture()
                .onChanged { value in
                    viewModel.onHandDrag(translation: CGSize(
                        width: value.translation.width - dragStartPoint.x,
                        height: value.translation.height - dragStartPoint.y
                    ))
                    dragStartPoint = CGPoint(x: value.translation.width, y: value.translation.height)
                }
                .onEnded { _ in
                    dragStartPoint = .zero
                }
        )
    }
}
