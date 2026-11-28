//
//  SpeechReader.swift
//  Natyarambha
//
//  Reads a lesson aloud, one utterance per paragraph so the paragraph being
//  spoken can be highlighted (the prototype's "Listen" button).
//

import AVFoundation
import Observation
import os

@Observable
final class SpeechReader: NSObject, AVSpeechSynthesizerDelegate {
    enum State { case idle, playing, paused }

    private(set) var state: State = .idle
    /// Index of the paragraph being read; -1 is the title and headline.
    private(set) var activeIndex = -1
    /// Which lesson the reader was started for.
    private(set) var lessonID: String?

    private let synthesizer = AVSpeechSynthesizer()
    private let indexes = OSAllocatedUnfairLock(initialState: [ObjectIdentifier: Int]())
    private let lastUtterance = OSAllocatedUnfairLock<ObjectIdentifier?>(initialState: nil)

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    var isActive: Bool { state != .idle }

    func start(lessonID: String, parts: [(index: Int, text: String)]) {
        synthesizer.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)

        let voices = AVSpeechSynthesisVoice.speechVoices()
        let voice = voices.first { $0.language.replacingOccurrences(of: "_", with: "-").lowercased() == "en-in" }
            ?? voices.first { $0.language.lowercased().hasPrefix("en") }

        self.lessonID = lessonID
        state = .playing
        indexes.withLock { $0.removeAll() }
        for (offset, part) in parts.enumerated() {
            let utterance = AVSpeechUtterance(string: part.text)
            utterance.voice = voice
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
            let id = ObjectIdentifier(utterance)
            indexes.withLock { $0[id] = part.index }
            if offset == parts.count - 1 { lastUtterance.withLock { $0 = id } }
            synthesizer.speak(utterance)
        }
    }

    func toggle(lessonID: String, parts: @autoclosure () -> [(index: Int, text: String)]) {
        if state == .idle || self.lessonID != lessonID {
            start(lessonID: lessonID, parts: parts())
        } else if state == .playing {
            synthesizer.pauseSpeaking(at: .word)
            state = .paused
        } else {
            synthesizer.continueSpeaking()
            state = .playing
        }
    }

    func stop() {
        guard state != .idle else { return }
        synthesizer.stopSpeaking(at: .immediate)
        state = .idle
        activeIndex = -1
    }

    // MARK: AVSpeechSynthesizerDelegate

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        let index = indexes.withLock { $0[id] }
        Task { @MainActor [weak self] in
            guard let self, self.state != .idle, let index else { return }
            self.activeIndex = index
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        let isLast = lastUtterance.withLock { $0 == id }
        guard isLast else { return }
        Task { @MainActor [weak self] in
            guard let self, self.state != .idle else { return }
            self.state = .idle
            self.activeIndex = -1
        }
    }
}
