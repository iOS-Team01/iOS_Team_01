//
//  RecordingsLibraryView.swift
//  Natyarambha
//
//  "My Recordings": takes grouped by adavu variation (up to five each). Each
//  row plays inline; the ••• menu renames, shares or deletes. Tap a row to
//  watch it full screen.
//

import SwiftUI

struct RecordingsLibraryView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: RecordingsViewModel

    @State private var isScrolled = false
    @State private var shareURL: URL?

    var body: some View {
        ZStack(alignment: .top) {
            palette.bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("My Recordings")
                        .cssFont(34, .bold, tracking: -0.01)
                        .foregroundStyle(.white)
                        .padding(.bottom, 6)

                    if viewModel.groups.isEmpty {
                        emptyState.padding(.top, 22)
                    } else {
                        ForEach(viewModel.groups) { group in
                            groupSection(group)
                        }
                    }

                    SmallPrint(text: "Recordings stay on this device and are never uploaded.")
                        .padding(.top, 18)
                }
                .padding(.horizontal, 16)
                .padding(.top, 62)
                .padding(.bottom, 120)
            }
            .tracksScrolled($isScrolled)

            ScreenNavBar(isScrolled: isScrolled) {
                Button {
                    viewModel.back()
                } label: {
                    HStack(spacing: 2) {
                        AppIcon(kind: .back, size: 20, color: palette.acc)
                        Text("Profile").font(.system(size: 17))
                    }
                    .foregroundStyle(palette.acc)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel("Back to Profile")
            } trailing: {
                EmptyView()
            }

            VStack {
                Spacer()
                BottomActionBar {
                    PrimaryButton(action: { viewModel.practice() }) {
                        AppIcon(kind: .record, size: 20, color: palette.primaryText)
                        Text(viewModel.groups.isEmpty ? "Record an adavu" : "Record another")
                    }
                }
            }

            if let target = viewModel.deleteTarget {
                DeleteRecordingAlert(item: target) {
                    viewModel.delete(target)
                } onCancel: {
                    viewModel.deleteTarget = nil
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .animation(.easeOut(duration: 0.2), value: viewModel.deleteTarget?.id)
        .onDisappear { viewModel.stopInline() }
        // ••• menu
        .confirmationDialog(
            viewModel.menuTarget?.title ?? "",
            isPresented: Binding(get: { viewModel.menuTarget != nil }, set: { if !$0 { viewModel.menuTarget = nil } }),
            titleVisibility: .visible,
            presenting: viewModel.menuTarget
        ) { item in
            Button("Rename") { viewModel.beginRename(item) }
            if let url = item.attempt.videoURL {
                Button("Share") { shareURL = url }
            }
            Button("Delete", role: .destructive) { viewModel.confirmDelete(item) }
            Button("Cancel", role: .cancel) {}
        }
        // Rename
        .alert(
            "Rename recording",
            isPresented: Binding(get: { viewModel.renameTarget != nil }, set: { if !$0 { viewModel.renameTarget = nil } })
        ) {
            TextField("Name", text: $viewModel.renameText)
                .textInputAutocapitalization(.sentences)
            Button("Save") { viewModel.commitRename() }
            Button("Cancel", role: .cancel) { viewModel.renameTarget = nil }
        } message: {
            Text("Give this take a name you'll recognise.")
        }
        .sheet(isPresented: Binding(get: { shareURL != nil }, set: { if !$0 { shareURL = nil } })) {
            if let shareURL {
                ShareSheet(items: [shareURL])
                    .presentationDetents([.medium, .large])
            }
        }
    }

    // MARK: Group

    private func groupSection(_ group: RecordingGroup) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(group.title)
                    .cssFont(15, .semibold)
                    .foregroundStyle(.white)
                Spacer()
                Text(group.countText)
                    .font(.system(size: 13))
                    .foregroundStyle(group.isFull ? palette.acc : palette.tx2)
                    .monospacedDigit()
            }
            .padding(.horizontal, 4)

            ForEach(group.items) { item in
                RecordingRowView(viewModel: viewModel, item: item)
                if viewModel.hasFailed(item) {
                    playbackFailedBanner(item)
                }
            }

            if group.isFull {
                limitBanner
            }
        }
        .padding(.top, 22)
    }

    private func playbackFailedBanner(_ item: RecordingItem) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color(hex: 0xFF6961))
            Text("This recording couldn't be played.")
                .font(.system(size: 14))
                .foregroundStyle(.white)
            Spacer(minLength: 8)
            Button("Try Again") { viewModel.retry(item) }
                .cssFont(15, .semibold)
                .foregroundStyle(palette.acc)
                .frame(minHeight: 44)
        }
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(r: 255, g: 105, b: 97, a: 0.08))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(r: 255, g: 105, b: 97, a: 0.7), lineWidth: 1))
        )
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var limitBanner: some View {
        HStack(alignment: .top, spacing: 10) {
            AppIcon(kind: .info, size: 18, color: palette.acc)
            Text(RecordingPolicy.limitMessage)
                .font(.system(size: 14))
                .foregroundStyle(palette.acc)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(palette.acc.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(palette.acc.opacity(0.6), lineWidth: 1))
        )
    }

    // MARK: Empty

    private var emptyState: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [palette.c1, palette.c2], center: UnitPoint(x: 0.35, y: 0.3),
                                         startRadius: 0, endRadius: 70))
                    .overlay(Circle().stroke(palette.line, lineWidth: 1))
                    .frame(width: 120, height: 120)
                DancerFigureView(adavu: 0, height: 96)
            }
            Text("No recordings yet")
                .cssFont(20, .semibold)
                .foregroundStyle(.white)
            Text("Switch an adavu to Practice and record yourself. Up to \(RecordingPolicy.maxPerVariation) takes of each variation are kept here.")
                .font(.system(size: 15))
                .foregroundStyle(palette.tx2)
                .multilineTextAlignment(.center)
                .cssLineHeight(1.4, fontSize: 15)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 28)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 24).fill(palette.card))
    }
}

// MARK: - Row

/// One take: thumbnail with inline play, name, date and length, music tag,
/// playback status and the ••• menu.
struct RecordingRowView: View {
    @Environment(\.palette) private var palette
    let viewModel: RecordingsViewModel
    let item: RecordingItem

    var body: some View {
        let playing = viewModel.isPlayingInline(item)
        let failed = viewModel.hasFailed(item)
        let isCurrent = viewModel.inlineID == item.id

        HStack(spacing: 14) {
            thumbnail(playing: playing, isCurrent: isCurrent)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .cssFont(17, .semibold)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(item.attempt.shortDetail)
                    .font(.system(size: 13))
                    .monospacedDigit()
                    .foregroundStyle(palette.tx2)
                if item.attempt.hasMusic {
                    HStack(spacing: 4) {
                        AppIcon(kind: .music, size: 12, color: palette.tx2, lineWidth: 2.2)
                        Text("With music")
                    }
                    .font(.system(size: 13))
                    .foregroundStyle(palette.tx2)
                }
                if failed {
                    Text("Playback failed")
                        .cssFont(13, .semibold)
                        .foregroundStyle(Color(hex: 0xFF6961))
                } else if playing {
                    Text("Playing")
                        .cssFont(13, .semibold)
                        .foregroundStyle(palette.acc)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { viewModel.open(item) }

            Button {
                viewModel.menuTarget = item
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(palette.tx2)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("More options for \(item.title)")
        }
        .padding(.leading, 10)
        .padding(.trailing, 4)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(palette.card)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(isCurrent ? palette.line : Color.white.opacity(0.06), lineWidth: 1))
        )
        .accessibilityElement(children: .contain)
    }

    private func thumbnail(playing: Bool, isCurrent: Bool) -> some View {
        Button {
            viewModel.togglePlayback(item)
        } label: {
            Color(hex: 0x121213)
                .frame(width: 108, height: 64)
                .overlay {
                    if isCurrent, let player = viewModel.inlinePlayer {
                        PlayerLayerView(player: player)
                    } else if let url = item.attempt.videoURL {
                        VideoPoster(localVideo: url, videoID: "")
                    }
                }
                .overlay {
                    AppIcon(kind: playing ? .pause : .playTriangle, size: 14, color: .white, lineWidth: 2.6)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color.black.opacity(0.55)))
                        .opacity(playing ? 0.75 : 1)
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.08), lineWidth: 1))
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(playing ? "Pause \(item.title)" : "Play \(item.title)")
    }
}

// MARK: - Delete alert

/// Themed confirmation, matching the mockup's filled red Delete.
struct DeleteRecordingAlert: View {
    @Environment(\.palette) private var palette
    let item: RecordingItem
    let onDelete: () -> Void
    let onCancel: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea().onTapGesture(perform: onCancel)

            VStack(spacing: 8) {
                Text("Delete this recording?")
                    .cssFont(19, .semibold)
                    .foregroundStyle(.white)
                Text("“\(item.title)” will be permanently removed from your saved recordings.")
                    .font(.system(size: 14))
                    .foregroundStyle(palette.tx2)
                    .multilineTextAlignment(.center)
                    .cssLineHeight(1.35, fontSize: 14)
                    .padding(.bottom, 8)

                Button(action: onDelete) {
                    Text("Delete")
                        .cssFont(17, .semibold)
                        .foregroundStyle(Color(hex: 0x2A0A07))
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(Capsule().fill(Color(hex: 0xE0695A)))
                }
                .buttonStyle(PressScaleStyle())

                Button(action: onCancel) {
                    Text("Cancel")
                        .cssFont(17, .semibold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(Capsule().fill(Color.black.opacity(0.45)).overlay(Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1)))
                }
                .buttonStyle(PressScaleStyle())
            }
            .padding(20)
            .frame(width: 300)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(palette.card)
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(palette.line, lineWidth: 1))
                    .shadow(color: .black.opacity(0.5), radius: 30, y: 20)
            )
        }
        .accessibilityAddTraits(.isModal)
    }
}

#Preview {
    let progress = ProgressStore(defaults: UserDefaults(suiteName: "preview.recordings.v2")!)
    // Sample takes made from the bundled demo clips.
    if progress.attempts(for: 0).isEmpty {
        let samples: [(clip: String, adavu: Int, variation: Int, title: String?, music: Bool, hoursAgo: Double)] = [
            ("Thattadavu1", 0, 0, nil, true, 2),
            ("Thattadavu2", 0, 0, "Speed run", true, 30),
            ("Thattadavu3", 1, 1, "Take 5", false, 60)
        ]
        for s in samples {
            guard let src = LocalVideoStore.url(forAsset: s.clip) else { continue }
            let take = RecordingStore.newTakeURL()
            try? FileManager.default.copyItem(at: src, to: take)
            var attempt = AdavuAttempt(variation: s.variation, duration: 40, recordedAt: .now.addingTimeInterval(-s.hoursAgo * 3600),
                                       fileName: RecordingStore.keep(take), withMusic: s.music)
            attempt.title = s.title
            progress.addAttempt(attempt, to: s.adavu, adavuName: "Tatta", variationName: "variation 1")
        }
    }
    let viewModel = RecordingsViewModel(adavus: DefaultAdavuRepository().adavusSync(), navigator: AppCoordinator(),
                                        progress: progress, toasts: ToastCenter(), sheets: SheetCenter())
    return RecordingsLibraryView(viewModel: viewModel)
        .environment(ToastCenter())
        .environment(SheetCenter())
        .preferredColorScheme(.dark)
}
