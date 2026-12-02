//
//  RecordingsViewModel.swift
//  Natyarambha
//
//  "My Recordings": takes grouped by adavu variation, played inline in their
//  row, with rename, share and delete. Videos are read from on-device storage
//  (RecordingStore); a take that can't be played offers Try Again.
//

import SwiftUI
import AVFoundation
import Observation

@Observable
final class RecordingsViewModel {
    let adavus: [Adavu]

    /// Adavu to show, or nil for all.
    var filter: Int?
    /// The recording open in the full-screen player.
    var playingID: UUID?

    // Inline playback in the list
    private(set) var inlineID: UUID?
    private(set) var isInlinePlaying = false
    private(set) var failedIDs: Set<UUID> = []
    private(set) var inlinePlayer: AVPlayer?
    private var statusTask: Task<Void, Never>?
    private var endObserver: NSObjectProtocol?

    // Menus and dialogs
    var menuTarget: RecordingItem?
    var renameTarget: RecordingItem?
    var renameText = ""
    var deleteTarget: RecordingItem?

    private weak var navigator: RecordingsNavigating?
    private let progress: ProgressStore
    private let toasts: ToastCenter
    private let sheets: SheetCenter

    init(adavus: [Adavu], navigator: RecordingsNavigating, progress: ProgressStore,
         toasts: ToastCenter, sheets: SheetCenter) {
        self.adavus = adavus
        self.navigator = navigator
        self.progress = progress
        self.toasts = toasts
        self.sheets = sheets
    }

    // MARK: Items

    /// Every take, newest first.
    var allItems: [RecordingItem] {
        progress.attempts
            .flatMap { adavu, list in
                list.enumerated().map { offset, attempt in
                    RecordingItem(
                        attempt: attempt,
                        adavu: adavu,
                        adavuName: adavus[safe: adavu]?.name ?? "Adavu \(adavu + 1)",
                        variationName: adavus[safe: adavu]?.variations[safe: attempt.variation]?.name ?? "Variation \(attempt.variation + 1)",
                        number: offset + 1
                    )
                }
            }
            .sorted { $0.attempt.recordedAt > $1.attempt.recordedAt }
    }

    var items: [RecordingItem] {
        guard let filter else { return allItems }
        return allItems.filter { $0.adavu == filter }
    }

    /// One group per adavu variation, in syllabus order; newest take first.
    var groups: [RecordingGroup] {
        let byGroup = Dictionary(grouping: items, by: \.groupID)
        return byGroup.values
            .compactMap { list -> RecordingGroup? in
                guard let first = list.first else { return nil }
                return RecordingGroup(
                    adavu: first.adavu,
                    variation: first.attempt.variation,
                    title: "\(first.adavuName) Adavu · Variation \(first.attempt.variation + 1)",
                    items: list.sorted { $0.attempt.recordedAt > $1.attempt.recordedAt }
                )
            }
            .sorted { ($0.adavu, $0.variation) < ($1.adavu, $1.variation) }
    }

    func item(_ id: UUID?) -> RecordingItem? {
        guard let id else { return nil }
        return allItems.first { $0.id == id }
    }

    /// Bundled demonstration of the same variation, if there is one.
    func demoVideo(for item: RecordingItem) -> URL? {
        adavus[safe: item.adavu]?.variations[safe: item.attempt.variation]?.video
            .flatMap(LocalVideoStore.url(forAsset:))
    }

    // MARK: Navigation

    func back() {
        stopInline()
        navigator?.popRecordings()
    }

    func practice() {
        stopInline()
        navigator?.practiceAdavus()
    }

    /// Opens the full-screen player.
    func open(_ item: RecordingItem) {
        stopInline()
        playingID = item.id
        navigator?.pushRecordings(.player(item.id))
    }

    // MARK: Inline playback

    func isPlayingInline(_ item: RecordingItem) -> Bool { inlineID == item.id && isInlinePlaying }
    func hasFailed(_ item: RecordingItem) -> Bool { failedIDs.contains(item.id) }

    /// Play / pause button on a row.
    func togglePlayback(_ item: RecordingItem) {
        if inlineID == item.id, let player = inlinePlayer {
            if isInlinePlaying { player.pause() } else { player.play() }
            isInlinePlaying.toggle()
            return
        }
        startInline(item)
    }

    func retry(_ item: RecordingItem) {
        failedIDs.remove(item.id)
        startInline(item)
    }

    private func startInline(_ item: RecordingItem) {
        stopInline()
        guard let url = item.attempt.videoURL else {
            failedIDs.insert(item.id)
            return
        }
        failedIDs.remove(item.id)
        AudioSessionActivator.activate(.playback, mode: .moviePlayback)

        let playerItem = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: playerItem)
        inlinePlayer = player
        inlineID = item.id
        isInlinePlaying = true

        // Watch the item until it is ready or has failed.
        let id = item.id
        statusTask = Task { [weak self] in
            for _ in 0..<40 {
                try? await Task.sleep(for: .milliseconds(250))
                switch playerItem.status {
                case .failed:
                    self?.markFailed(id)
                    return
                case .readyToPlay:
                    return
                default:
                    continue
                }
            }
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: AVPlayerItem.didPlayToEndTimeNotification, object: playerItem, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.inlinePlayer?.seek(to: .zero)
                self?.isInlinePlaying = false
            }
        }
        player.play()
    }

    private func markFailed(_ id: UUID) {
        failedIDs.insert(id)
        if inlineID == id { stopInline() }
    }

    func stopInline() {
        inlinePlayer?.pause()
        inlinePlayer = nil
        inlineID = nil
        isInlinePlaying = false
        statusTask?.cancel()
        statusTask = nil
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = nil
    }

    // MARK: Rename

    func beginRename(_ item: RecordingItem) {
        renameText = item.title
        renameTarget = item
    }

    func commitRename() {
        guard let item = renameTarget else { return }
        progress.renameAttempt(id: item.id, in: item.adavu, to: renameText)
        renameTarget = nil
    }

    // MARK: Compare

    func showDemo(for item: RecordingItem) {
        let demo = demoVideo(for: item)
        sheets.present("\(item.adavuName) · \(item.variationName)") {
            VideoSheetPlayer(localVideo: demo, caption: "The demonstration for this variation. Compare it with your take.",
                             accessibilityTitle: "Demonstration")
                .padding(.top, 4)
        }
    }

    // MARK: Delete

    func confirmDelete(_ item: RecordingItem) { deleteTarget = item }

    /// Removes a take. Undo restores it; otherwise the file goes once the toast does.
    func delete(_ item: RecordingItem) {
        deleteTarget = nil
        if inlineID == item.id { stopInline() }
        let list = progress.attempts(for: item.adavu)
        guard let index = list.firstIndex(where: { $0.id == item.id }),
              let removed = progress.removeAttempt(at: index, from: item.adavu) else { return }

        // Keep the full-screen player on a neighbouring take, or close it.
        if playingID == item.id {
            let remaining = items
            if remaining.isEmpty {
                navigator?.popRecordings()
            } else {
                playingID = remaining.first?.id
            }
        }

        var restored = false
        toasts.show("Recording deleted") { [weak self] in
            restored = true
            self?.progress.insertAttempt(removed, at: index, to: item.adavu)
        }
        Task {
            try? await Task.sleep(for: .seconds(5))
            if !restored, let file = removed.fileName { RecordingStore.delete(file) }
        }
    }
}
