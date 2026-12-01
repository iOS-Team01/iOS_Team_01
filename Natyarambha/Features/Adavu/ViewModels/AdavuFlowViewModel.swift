//
//  AdavuFlowViewModel.swift
//  Natyarambha
//
//  Shared state of the Adavu flow: which adavu and variation are open, and
//  the intents that move between ring, variations, detail, camera and
//  attempts.
//

import SwiftUI
import Observation

@Observable
final class AdavuFlowViewModel {
    let adavus: [Adavu]

    /// The adavu opened from the ring.
    private(set) var current = 0
    /// The variation opened from the carousel.
    private(set) var variation = 0

    let ring: AdavuRingViewModel
    let recording: RecordingViewModel

    private weak var navigator: AdavuNavigating?
    private let progress: ProgressStore
    private let toasts: ToastCenter
    private let sheets: SheetCenter

    init(adavus: [Adavu], navigator: AdavuNavigating, progress: ProgressStore,
         toasts: ToastCenter, sheets: SheetCenter, haptics: HapticPlaying) {
        self.adavus = adavus
        self.navigator = navigator
        self.progress = progress
        self.toasts = toasts
        self.sheets = sheets
        ring = AdavuRingViewModel(count: adavus.count)
        recording = RecordingViewModel()
        recording.onSave = { [weak self] seconds, take, music in self?.saveAttempt(duration: seconds, take: take, withMusic: music) }
        recording.onDeleted = { [weak self] undo in
            self?.toasts.show("Recording deleted", undo: undo)
        }
        recording.onClose = { [weak self] in self?.navigator?.dismissCover() }
        recording.onDenied = { [weak self] in
            self?.navigator?.dismissCover()
            self?.toasts.show("Camera is off. Turn it on in Settings to record.")
        }
    }

    var mode: LearningMode { navigator?.mode ?? .learn }
    var isLearn: Bool { mode == .learn }
    var currentAdavu: Adavu { adavus[current] }
    var currentVariation: AdavuVariation { currentAdavu.variations[variation] }

    func attempts(for index: Int) -> [AdavuAttempt] { progress.attempts(for: index) }
    var currentAttempts: [AdavuAttempt] { progress.attempts(for: current) }

    // MARK: Navigation

    func toggleMode() { navigator?.toggleMode() }
    func back() { navigator?.popAdavu() }

    /// Centre of the ring tapped: open the selected adavu's variations.
    func openSelectedAdavu() {
        current = ring.selected
        navigator?.push(.variations)
    }

    /// Learn opens the detail; Practice goes straight to the camera.
    func openVariation(_ index: Int) {
        variation = index
        if isLearn {
            navigator?.push(.detail)
        } else {
            openCamera()
        }
    }

    func openCamera() {
        sheets.dismiss()
        // Each variation keeps at most a few takes.
        guard progress.attemptCount(adavu: current, variation: variation) < RecordingPolicy.maxPerVariation else {
            toasts.show(RecordingPolicy.limitMessage, actionTitle: "Manage") { [weak self] in
                self?.navigator?.openRecordings(adavu: nil, playing: nil)
            }
            return
        }
        recording.prepare(
            title: "\(currentAdavu.name) · \(currentVariation.name)",
            practiceAudio: currentVariation.practiceAudio.flatMap(LocalVideoStore.url(forAudioAsset:))
        )
        navigator?.presentAdavuCamera()
    }

    func showAttempts() {
        guard navigator?.isShowing(.attempts) != true else { return }
        navigator?.push(.attempts)
    }

    /// Ring "attempts" pill (Practice mode): attempts of the selected adavu.
    func showAttemptsForSelection() {
        current = ring.selected
        guard !currentAttempts.isEmpty else { return }
        showAttempts()
    }

    // MARK: Attempts

    private func saveAttempt(duration: Int, take: URL?, withMusic: Bool) {
        // Move the take out of tmp into on-device storage.
        let fileName = take.flatMap(RecordingStore.keep)
        progress.addAttempt(
            AdavuAttempt(variation: variation, duration: duration, recordedAt: .now, fileName: fileName,
                         withMusic: withMusic && fileName != nil),
            to: current,
            adavuName: currentAdavu.name,
            variationName: "variation \(variation + 1)"
        )
        navigator?.dismissCover()
        if !isLearn || navigator?.isShowing(.attempts) == true {
            showAttempts()
        }
        toasts.show("Saved to your attempts")
    }

    func deleteAttempt(at index: Int) {
        let adavuIndex = current
        guard let removed = progress.removeAttempt(at: index, from: adavuIndex) else { return }
        sheets.dismiss()
        var restored = false
        toasts.show("Recording deleted") { [weak self] in
            restored = true
            self?.progress.insertAttempt(removed, at: index, to: adavuIndex)
        }
        // Remove the file once Undo is no longer offered.
        Task {
            try? await Task.sleep(for: .seconds(5))
            if !restored, let file = removed.fileName { RecordingStore.delete(file) }
        }
    }

    // MARK: Sheets

    func showInfo() {
        sheets.present("About adavus") { AdavuInfoSheet() }
    }

    func showVideo() {
        let adavuIndex = current
        let adavuName = currentAdavu.name
        let localVideo = currentVariation.video.flatMap(LocalVideoStore.url(forAsset:))
        sheets.present(adavuName) {
            AdavuVideoSheet(adavuIndex: adavuIndex, adavuName: adavuName, localVideo: localVideo) { [weak self] in
                self?.openCamera()
            }
        }
    }

    /// Watches a saved take in the full-screen recordings player.
    func showAttempt(at index: Int) {
        guard let attempt = currentAttempts[safe: index] else { return }
        navigator?.openRecordings(adavu: current, playing: attempt.id)
    }
}
