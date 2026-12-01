//
//  ViniyogaDetailView.swift
//  Natyarambha
//

import SwiftUI

struct ViniyogaDetailView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: MudraFlowViewModel

    @State private var isPlayingPreview = false
    @State private var previewProgress: Double = 0

    var body: some View {
        let mudra = viewModel.currentMudra
        let viniyoga = viewModel.currentViniyoga
        let isRead = viewModel.isReadSetForCurrentMudra.contains(viewModel.currentViniyogaIndex)
        let isAllRead = viewModel.isAllViniyogasRead
        let totalCount = mudra.viniyogas.count

        ZStack(alignment: .top) {
            palette.bg
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Nav
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back") {
                        viewModel.back()
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        Button {
                            if viewModel.currentViniyogaIndex > 0 {
                                isPlayingPreview = false
                                previewProgress = 0
                                viewModel.currentViniyogaIndex -= 1
                            }
                        } label: {
                            AppIcon(kind: .back, size: 20, color: .white)
                                .frame(width: 44, height: 44)
                                .background(GlassBackground(shape: Circle()))
                        }
                        .buttonStyle(PressScaleStyle())
                        .disabled(viewModel.currentViniyogaIndex == 0)
                        .opacity(viewModel.currentViniyogaIndex == 0 ? 0.3 : 1)

                        Button {
                            if viewModel.currentViniyogaIndex < totalCount - 1 {
                                isPlayingPreview = false
                                previewProgress = 0
                                viewModel.currentViniyogaIndex += 1
                            }
                        } label: {
                            AppIcon(kind: .forward, size: 20, color: .white)
                                .frame(width: 44, height: 44)
                                .background(GlassBackground(shape: Circle()))
                        }
                        .buttonStyle(PressScaleStyle())
                        .disabled(viewModel.currentViniyogaIndex == totalCount - 1)
                        .opacity(viewModel.currentViniyogaIndex == totalCount - 1 ? 0.3 : 1)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 10)

                // Scrollable content
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        EyebrowText(
                            text: "\(mudra.name) · Viniyoga \(viewModel.currentViniyogaIndex + 1) of \(totalCount)",
                            color: palette.acc
                        )
                        Text(viniyoga.name)
                            .cssFont(viniyoga.name.count > 16 ? 34 : 44, .light, tracking: -0.02)
                            .foregroundStyle(.white)
                            .padding(.top, 2)

                        // Video frame
                        if let localVideo = Self.localVideo(for: mudra, viniyoga: viniyoga) {
                            LocalVideoPlayer(url: localVideo, title: "\(mudra.name) \(viniyoga.name) viniyoga video")
                                .id(viewModel.currentViniyogaIndex)
                                .padding(.top, 20)
                        } else {
                            videoPlaceholder(mudra: mudra)
                                .padding(.top, 20)

                            // YouTube link
                            Link(destination: URL(string: "https://youtu.be/hrXxqPRtPYk")!) {
                                Text("Open sample video in YouTube")
                                    .font(.system(size: 15))
                                    .foregroundStyle(palette.acc)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.top, 12)
                            }
                        }

                        // What it expresses
                        Text("What it expresses")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(1.0)
                            .textCase(.uppercase)
                            .foregroundStyle(palette.tx2)
                            .padding(.top, 28)
                            .padding(.bottom, 8)

                        GroupedCard {
                            GroupedParagraph(text: viniyoga.meaning)
                        }

                        // How it is used in dance
                        Text("How it is used in dance")
                            .font(.system(size: 13, weight: .semibold))
                            .tracking(1.0)
                            .textCase(.uppercase)
                            .foregroundStyle(palette.tx2)
                            .padding(.top, 28)
                            .padding(.bottom, 8)

                        GroupedCard {
                            GroupedParagraph(text: viniyoga.usage)
                        }

                        Text("Viniyogas from the Abhinaya Darpana. Videos are placeholders.")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.white.opacity(0.4))
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 14)

                        Spacer(minLength: 110)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                }
            }

            // Bottom bar
            VStack {
                Spacer()
                ZStack(alignment: .bottom) {
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: palette.bg, location: 0.55)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 110)
                    .allowsHitTesting(false)

                    Group {
                        if isAllRead {
                            PrimaryButton("Complete lesson") {
                                viewModel.completeLesson()
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)
                        } else if isRead {
                            PrimaryButton(height: 54, action: {
                                viewModel.toggleCurrentViniyogaRead()
                            }) {
                                HStack(spacing: 8) {
                                    AppIcon(kind: .check, size: 20, color: palette.primaryText, lineWidth: 3)
                                    Text("Read")
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)
                        } else {
                            PrimaryButton("Mark as read") {
                                viewModel.toggleCurrentViniyogaRead()
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)
                        }
                    }
                }
            }

            // Celebration Burst Overlay
            if viewModel.isBurstVisible {
                MudraLessonBurstOverlay {
                    viewModel.isBurstVisible = false
                }
                .transition(.opacity)
                .zIndex(20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .task(id: isPlayingPreview) {
            guard isPlayingPreview else { return }
            while !Task.isCancelled && isPlayingPreview {
                try? await Task.sleep(for: .milliseconds(200))
                guard !Task.isCancelled && isPlayingPreview else { break }
                if previewProgress >= 1.0 {
                    previewProgress = 0
                } else {
                    previewProgress = min(1.0, previewProgress + 0.04)
                }
            }
        }
    }

    /// Bundled demonstration clips. A viniyoga's own clip is named
    /// "<mudra>_<viniyoga>.mov" in lowercase without spaces (e.g.
    /// "pataka_khandanae.mov"); otherwise the mudra's general clip is used.
    private static func localVideo(for mudra: Mudra, viniyoga: Viniyoga) -> URL? {
        let key = "\(mudra.name)_\(viniyoga.name)".lowercased().replacingOccurrences(of: " ", with: "")
        if let own = Bundle.main.url(forResource: key, withExtension: "mov") { return own }
        return switch mudra.name {
        case "Pataka": Bundle.main.url(forResource: "pataka_viniyoga", withExtension: "mov")
        default: nil
        }
    }

    private func videoPlaceholder(mudra: Mudra) -> some View {
        Button {
            isPlayingPreview.toggle()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.clear)
                    .overlay(
                        OrbFill(
                            center: UnitPoint(x: 0.4, y: 0.3),
                            end: 0.88,
                            extent: .closestSide,
                            bronzeInPractice: true
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(palette.line, lineWidth: 1)
                    )

                // Silhouette
                HandGlyphView(
                    code: mudra.code,
                    pair: viewModel.currentFamily.isDoubleHand,
                    color: Color.white.opacity(isPlayingPreview ? 0.35 : 0.1),
                    lineWidth: 2.6,
                    height: 160
                )
                .scaleEffect(isPlayingPreview ? 1.04 : 1.0)
                .animation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true), value: isPlayingPreview)

                // Play / Pause button
                Circle()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: 64, height: 64)
                    .overlay {
                        if isPlayingPreview {
                            HStack(spacing: 5) {
                                RoundedRectangle(cornerRadius: 2).fill(.white).frame(width: 4, height: 20)
                                RoundedRectangle(cornerRadius: 2).fill(.white).frame(width: 4, height: 20)
                            }
                        } else {
                            AppIcon(kind: .playTriangle, size: 30, color: .white)
                        }
                    }
                    .opacity(isPlayingPreview ? 0.35 : 1.0)

                // Bottom scrubber + placeholder tag
                VStack(spacing: 6) {
                    Spacer()
                    if isPlayingPreview || previewProgress > 0 {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.2))
                                Capsule().fill(palette.acc).frame(width: geo.size.width * previewProgress)
                            }
                        }
                        .frame(height: 4)
                        .padding(.horizontal, 16)
                    } else {
                        Text("VIDEO PLACEHOLDER")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(1.0)
                            .foregroundStyle(Color.white.opacity(0.5))
                    }
                }
                .padding(.bottom, 10)
            }
            .aspectRatio(16 / 9, contentMode: .fit)
        }
        .buttonStyle(.plain)
    }
}

/// A 16:9 bundled clip: poster with a play button, then inline playback.
private struct LocalVideoPlayer: View {
    @Environment(\.palette) private var palette
    let url: URL
    let title: String

    @State private var isPlaying = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [.black, palette.c2], startPoint: .topLeading, endPoint: .bottomTrailing)

            if isPlaying {
                LocalVideoView(url: url, title: title)
                    .transition(.opacity)
            } else {
                VideoPoster(localVideo: url, videoID: "")

                Button {
                    withAnimation(.easeOut(duration: 0.2)) { isPlaying = true }
                } label: {
                    Circle()
                        .fill(Color.black.opacity(0.4))
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1))
                        .frame(width: 60, height: 60)
                        .overlay(AppIcon(kind: .playTriangle, size: 28, color: .white))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel("Play video")
            }
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(palette.line, lineWidth: 1))
    }
}

/// Celebratory burst overlay when all viniyogas are completed (#burst).
struct MudraLessonBurstOverlay: View {
    @Environment(\.palette) private var palette
    let onDismiss: () -> Void

    @State private var progress: CGFloat = 0
    @State private var bellSwing: Double = 0
    @State private var rippleScale1: CGFloat = 0.6
    @State private var rippleOpacity1: Double = 0.9
    @State private var rippleScale2: CGFloat = 0.6
    @State private var rippleOpacity2: Double = 0.9

    var body: some View {
        ZStack {
            Color.black.opacity(0.82)
                .background(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture {
                    onDismiss()
                }

            VStack(spacing: 24) {
                ZStack {
                    // Progress circle
                    Circle()
                        .stroke(Color.white.opacity(0.14), lineWidth: 5)
                        .frame(width: 184, height: 184)

                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(palette.acc, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 184, height: 184)

                    // Expanding ripples
                    Circle()
                        .stroke(palette.acc, lineWidth: 2)
                        .frame(width: 140, height: 140)
                        .scaleEffect(rippleScale1)
                        .opacity(rippleOpacity1)

                    Circle()
                        .stroke(palette.acc, lineWidth: 2)
                        .frame(width: 140, height: 140)
                        .scaleEffect(rippleScale2)
                        .opacity(rippleOpacity2)

                    // Swinging bell
                    BellImage()
                        .frame(width: 84, height: 84 * BellLayout.aspect)
                        .rotationEffect(.degrees(bellSwing), anchor: UnitPoint(x: 0.5, y: 0.08))
                        .shadow(color: .black.opacity(0.6), radius: 14, y: 8)
                }
                .frame(width: 200, height: 200)

                Text("Lesson complete")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
            }
        }
        .task {
            withAnimation(.easeOut(duration: 1.0)) {
                progress = 1.0
            }
            withAnimation(.easeInOut(duration: 0.25).repeatCount(4, autoreverses: true).delay(0.5)) {
                bellSwing = -24
            }
            withAnimation(.easeOut(duration: 1.4).repeatCount(2, autoreverses: false).delay(0.5)) {
                rippleScale1 = 1.9
                rippleOpacity1 = 0
            }
            withAnimation(.easeOut(duration: 1.4).repeatCount(2, autoreverses: false).delay(0.9)) {
                rippleScale2 = 1.9
                rippleOpacity2 = 0
            }

            try? await Task.sleep(for: .milliseconds(2300))
            guard !Task.isCancelled else { return }
            onDismiss()
        }
    }
}
