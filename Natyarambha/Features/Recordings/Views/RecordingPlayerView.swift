//
//  RecordingPlayerView.swift
//  Natyarambha
//
//  Full-screen player for recorded takes. Swipe sideways for the next or
//  previous take; compare with the demonstration, share or delete.
//

import SwiftUI
import AVKit

struct RecordingPlayerView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: RecordingsViewModel

    @State private var confirmDelete = false

    var body: some View {
        let items = viewModel.items
        let current = viewModel.item(viewModel.playingID) ?? items.first
        let position = (items.firstIndex { $0.id == current?.id } ?? 0) + 1

        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back to recordings") { viewModel.back() }
                    Spacer()
                    if !items.isEmpty {
                        Text("\(position) of \(items.count)")
                            .cssFont(15, .semibold)
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .frame(height: 36)
                            .background(GlassBackground(shape: Capsule()))
                    }
                    Spacer()
                    if let url = current?.attempt.videoURL {
                        ShareLink(item: url) {
                            AppIcon(kind: .forward, size: 20, color: .white)
                                .rotationEffect(.degrees(-90))
                                .frame(width: 44, height: 44)
                                .background(GlassBackground(shape: Circle()))
                        }
                        .accessibilityLabel("Share recording")
                    } else {
                        NavBarSpacer()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                TabView(selection: $viewModel.playingID) {
                    ForEach(items) { item in
                        RecordingPage(item: item, isActive: item.id == current?.id)
                            .tag(Optional(item.id))
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .padding(.top, 12)

                if let current {
                    details(current)
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                        .padding(.bottom, 8)
                }
            }
        }
        .confirmationDialog("Delete this recording?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete recording", role: .destructive) {
                if let current { viewModel.delete(current) }
            }
        } message: {
            Text("It's removed from this device. You can undo for a few seconds.")
        }
    }

    private func details(_ item: RecordingItem) -> some View {
        let hasDemo = viewModel.demoVideo(for: item) != nil
        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .cssFont(22, .semibold)
                    .foregroundStyle(.white)
                Text("\(item.variationName) · \(item.attempt.durationText) · \(item.attempt.recordedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.system(size: 15))
                    .foregroundStyle(palette.tx2)
            }

            HStack(spacing: 10) {
                if hasDemo {
                    PrimaryButton(height: 50, action: { viewModel.showDemo(for: item) }) {
                        AppIcon(kind: .videoCamera, size: 20, color: palette.primaryText)
                        Text("Compare with demo")
                    }
                }
                SecondaryButton(title: "Delete", destructive: true) { confirmDelete = true }
                    .frame(maxWidth: hasDemo ? 120 : .infinity)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(palette.card)
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.08), lineWidth: 1))
        )
    }
}

/// One take. Only the visible page plays.
private struct RecordingPage: View {
    @Environment(\.palette) private var palette
    let item: RecordingItem
    let isActive: Bool

    @State private var player: AVPlayer?

    var body: some View {
        Group {
            if let url = item.attempt.videoURL {
                VideoPlayer(player: player)
                    .onAppear { prepare(url) }
                    .onChange(of: isActive) { _, active in
                        if active { player?.play() } else { player?.pause() }
                    }
                    .onDisappear { player?.pause() }
            } else {
                VStack(spacing: 10) {
                    DancerFigureView(adavu: item.adavu, height: 120).opacity(0.3)
                    Text("This recording isn't on this device any more.")
                        .font(.system(size: 15))
                        .foregroundStyle(palette.tx2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, 16)
        .accessibilityLabel("\(item.title) video")
    }

    private func prepare(_ url: URL) {
        if player == nil {
            AudioSessionActivator.activate(.playback, mode: .moviePlayback)
            player = AVPlayer(url: url)
        }
        if isActive { player?.play() }
    }
}
