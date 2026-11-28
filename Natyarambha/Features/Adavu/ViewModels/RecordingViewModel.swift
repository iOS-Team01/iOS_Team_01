//
//  RecordingViewModel.swift
//  Natyarambha
//
//  Camera screen state: ready → recording → review, with a running timer.
//  The camera feed itself is a placeholder in the prototype.
//

import SwiftUI
import Observation

@Observable
final class RecordingViewModel {
    enum Phase { case ready, recording, review }

    private(set) var phase: Phase = .ready
    private(set) var seconds = 0
    private(set) var title = ""
    private(set) var isPermissionPromptVisible = false
    private var permissionGranted = false
    private var timer: Task<Void, Never>?

    var onSave: ((Int) -> Void)?
    var onDeleted: ((_ undo: @escaping () -> Void) -> Void)?
    var onClose: (() -> Void)?
    var onDenied: (() -> Void)?

    var timeText: String { String(format: "%d:%02d", seconds / 60, seconds % 60) }

    var caption: String {
        phase == .recording ? "Recording. Tap to stop." : "Step back until your whole body fits the outline."
    }

    /// Called before the camera slides up.
    func prepare(title: String) {
        self.title = title
        seconds = 0
        withAnimation(.easeInOut(duration: 0.25)) { phase = .ready }
        isPermissionPromptVisible = !permissionGranted
    }

    func allowCamera() {
        permissionGranted = true
        isPermissionPromptVisible = false
    }

    func denyCamera() {
        isPermissionPromptVisible = false
        onDenied?()
    }

    func shutterTapped() {
        switch phase {
        case .ready:
            seconds = 0
            startTimer()
            withAnimation(.easeInOut(duration: 0.25)) { phase = .recording }
        case .recording:
            stopTimer()
            withAnimation(.easeInOut(duration: 0.25)) { phase = .review }
        case .review:
            break
        }
    }

    func close() {
        stopTimer()
        onClose?()
    }

    func retake() {
        seconds = 0
        withAnimation(.easeInOut(duration: 0.25)) { phase = .ready }
    }

    func save() {
        onSave?(seconds)
    }

    /// Deletes the take; the toast's Undo brings the review back.
    func delete() {
        withAnimation(.easeInOut(duration: 0.25)) { phase = .ready }
        onDeleted? { [weak self] in
            withAnimation(.easeInOut(duration: 0.25)) { self?.phase = .review }
        }
    }

    private func startTimer() {
        stopTimer()
        timer = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                self?.seconds += 1
            }
        }
    }

    private func stopTimer() {
        timer?.cancel()
        timer = nil
    }
}
