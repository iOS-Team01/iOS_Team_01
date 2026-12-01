//
//  RecordingViewModel.swift
//  Natyarambha
//
//  Camera screen state: ready → recording → review. Records the front camera
//  to a temporary file; saving hands the take to the flow, which moves it into
//  on-device storage.
//

import SwiftUI
import AVFoundation
import Observation

@Observable
final class RecordingViewModel {
    enum Phase { case ready, recording, review }

    private(set) var phase: Phase = .ready
    private(set) var seconds = 0
    private(set) var title = ""
    private(set) var isPermissionPromptVisible = false
    /// The camera is running and the preview can be shown.
    private(set) var isCameraLive = false
    /// No usable camera (e.g. the Simulator).
    private(set) var isCameraUnavailable = false
    /// The take being reviewed.
    private(set) var take: URL?
    /// Mixing the practice music into the take after it stops.
    private(set) var isMixing = false
    /// Music for this variation, played while recording.
    private(set) var music: PracticeMusicPlayer?

    let recorder = MovieRecorder()
    private var timer: Task<Void, Never>?
    private var startedAt: Date?
    /// A stop is in progress; ignore further shutter taps.
    private var isStopping = false

    /// Saves a take: its length in seconds, its temporary file, and whether
    /// the practice music is mixed in.
    var onSave: ((_ seconds: Int, _ take: URL?, _ withMusic: Bool) -> Void)?
    /// The current take has the practice music mixed in.
    private var takeHasMusic = false
    var onDeleted: ((_ undo: @escaping () -> Void) -> Void)?
    var onClose: (() -> Void)?
    var onDenied: (() -> Void)?

    var timeText: String { String(format: "%d:%02d", seconds / 60, seconds % 60) }

    var caption: String {
        if isCameraUnavailable { return "The camera isn't available on this device." }
        if isMixing { return "Adding the music to your take…" }
        switch phase {
        case .recording: return music == nil ? "Recording. Tap to stop." : "Dance to the music. Tap to stop."
        case .review: return "Happy with this take?"
        case .ready:
            return music == nil
                ? "Step back until your whole body fits the outline."
                : "Step back until your whole body fits the outline. The music starts when you record."
        }
    }

    /// Called before the camera slides up. `practiceAudio` is played during the
    /// take and mixed into the saved video.
    func prepare(title: String, practiceAudio: URL? = nil) {
        self.title = title
        music = practiceAudio.map { PracticeMusicPlayer(url: $0) }
        seconds = 0
        discardTake()
        isCameraUnavailable = false
        withAnimation(.easeInOut(duration: 0.25)) { phase = .ready }
        if MovieRecorder.isAuthorized {
            isPermissionPromptVisible = false
            startCamera()
        } else {
            // Explain why before the system asks.
            isPermissionPromptVisible = true
        }
    }

    func allowCamera() {
        isPermissionPromptVisible = false
        startCamera()
    }

    func denyCamera() {
        isPermissionPromptVisible = false
        onDenied?()
    }

    private func startCamera() {
        Task { [weak self] in
            guard let self else { return }
            switch await recorder.start() {
            case .ready:
                withAnimation(.easeInOut(duration: 0.3)) { self.isCameraLive = true }
            case .denied:
                self.onDenied?()
            case .unavailable:
                self.isCameraUnavailable = true
            }
        }
    }

    func shutterTapped() {
        switch phase {
        case .ready:
            guard isCameraLive else { return }
            discardTake()
            seconds = 0
            takeHasMusic = false
            let music = self.music
            recorder.startRecording(to: RecordingStore.newTakeURL()) {
                Task { @MainActor in music?.play(takeStarted: .now) }
            }
            startTimer()
            withAnimation(.easeInOut(duration: 0.25)) { phase = .recording }
        case .recording:
            guard !isStopping else { return }
            isStopping = true
            stopTimer()
            music?.stop()
            Task { [weak self] in
                guard let self else { return }
                defer { self.isStopping = false }
                var url = await self.recorder.stopRecording()
                if let startedAt = self.startedAt {
                    self.seconds = max(1, Int(Date().timeIntervalSince(startedAt).rounded()))
                }
                // Lay the original music track into the video.
                if let raw = url, let music = self.music {
                    self.isMixing = true
                    if let mixed = await PracticeAudioMixer.merge(video: raw, music: music.url, offset: music.offset) {
                        RecordingStore.discard(take: raw)
                        url = mixed
                        self.takeHasMusic = true
                    }
                    self.isMixing = false
                }
                self.take = url
                withAnimation(.easeInOut(duration: 0.25)) { self.phase = .review }
            }
        case .review:
            break
        }
    }

    func close() {
        stopTimer()
        music?.stop()
        if phase == .recording {
            Task { [weak self] in
                RecordingStore.discard(take: await self?.recorder.stopRecording())
            }
        }
        discardTake()
        recorder.stop()
        isCameraLive = false
        onClose?()
    }

    func retake() {
        discardTake()
        seconds = 0
        withAnimation(.easeInOut(duration: 0.25)) { phase = .ready }
    }

    func save() {
        let file = take
        take = nil
        recorder.stop()
        isCameraLive = false
        onSave?(seconds, file, takeHasMusic)
    }

    /// Deletes the take; the toast's Undo brings the review back. The file is
    /// kept until the next take, so Undo can restore it.
    func delete() {
        withAnimation(.easeInOut(duration: 0.25)) { phase = .ready }
        onDeleted? { [weak self] in
            guard let self, self.take != nil, self.phase == .ready else { return }
            withAnimation(.easeInOut(duration: 0.25)) { self.phase = .review }
        }
    }

    private func discardTake() {
        RecordingStore.discard(take: take)
        take = nil
    }

    private func startTimer() {
        stopTimer()
        startedAt = .now
        timer = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self, let startedAt = self.startedAt else { return }
                self.seconds = Int(Date().timeIntervalSince(startedAt))
            }
        }
    }

    private func stopTimer() {
        timer?.cancel()
        timer = nil
    }
}
