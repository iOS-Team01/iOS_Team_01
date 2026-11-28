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
        recording.onSave = { [weak self] seconds in self?.saveAttempt(duration: seconds) }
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
        recording.prepare(title: "\(currentAdavu.name) · \(currentVariation.name)")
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

    private func saveAttempt(duration: Int) {
        progress.addAttempt(
            AdavuAttempt(variation: variation, duration: duration, recordedAt: .now),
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
        toasts.show("Recording deleted") { [weak self] in
            self?.progress.insertAttempt(removed, at: index, to: adavuIndex)
        }
    }

    // MARK: Sheets

    func showInfo() {
        sheets.present("About adavus") { AdavuInfoSheet() }
    }

    func showVideo() {
        let adavuIndex = current
        let adavuName = currentAdavu.name
        sheets.present(adavuName) {
            AdavuVideoSheet(adavuIndex: adavuIndex, adavuName: adavuName) { [weak self] in
                self?.openCamera()
            }
        }
    }

    func showAttempt(at index: Int) {
        let attempt = currentAttempts[index]
        let adavuIndex = current
        let adavu = currentAdavu
        let variationName = adavu.variations[attempt.variation].name
        sheets.present("Attempt \(index + 1)") {
            AttemptPlaybackSheet(
                adavuIndex: adavuIndex,
                variationIndex: attempt.variation,
                durationSeconds: attempt.duration,
                detail: "\(adavu.name) · \(variationName) · \(attempt.durationText) · \(attempt.timeText)"
            ) { [weak self] in
                self?.deleteAttempt(at: index)
            }
        }
    }
}
