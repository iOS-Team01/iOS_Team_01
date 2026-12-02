//
//  RhythmSoundService.swift
//  Natyarambha
//
//  Taal sounds: a steady stomp ("tuck": thump plus clap) and singing-bowl
//  strikes, built from the same additive synth as the UI sounds. The
//  prototype's noise clap and pitch-dropping thump are approximated with
//  short inharmonic partials.
//

import AVFoundation
import Foundation

protocol RhythmSoundPlaying {
    /// Steady stomp for a hand action.
    func stomp(_ action: BeatAction)
    /// Singing-bowl tick on the syllable lane.
    func bowl(accent: Bool)
    /// A struck bowl with a longer ring (medallion tap, picker change).
    func strike(frequency: Double, velocity: Double, ring: Double)
    /// Recorded voice speaking a syllable; returns false if no clip exists.
    @discardableResult
    func voice(_ clip: String) -> Bool
}

final class RhythmSoundService: RhythmSoundPlaying {
    private let synth = ToneSynth()
    private let preferences: AppPreferences?
    /// Voice clips by resource name, loaded on first use.
    private var voices: [String: AVAudioPlayer] = [:]
    private var lastVoice: AVAudioPlayer?

    init(preferences: AppPreferences? = nil) {
        self.preferences = preferences
    }

    private var isOn: Bool { preferences?.soundsOn ?? true }

    @discardableResult
    func voice(_ clip: String) -> Bool {
        guard let player = voicePlayer(clip) else { return false }
        guard isOn else { return true }
        // Cut the previous syllable so fast speeds do not blur together.
        if let lastVoice, lastVoice !== player { lastVoice.stop() }
        player.currentTime = 0
        player.play()
        lastVoice = player
        return true
    }

    private func voicePlayer(_ clip: String) -> AVAudioPlayer? {
        if let cached = voices[clip] { return cached }
        guard let url = Bundle.main.url(forResource: clip, withExtension: "m4a"),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.prepareToPlay()
        voices[clip] = player
        return player
    }

    func stomp(_ action: BeatAction) {
        guard isOn else { return }
        switch action {
        case .clap:
            thump(frequency: 130, peak: 0.8, decay: 0.16)
            clap(peak: 0.5)
        case .finger:
            thump(frequency: 96, peak: 0.4, decay: 0.09)
        case .wave:
            thump(frequency: 76, peak: 0.45, decay: 0.12)
        }
    }

    func bowl(accent: Bool) {
        strike(frequency: accent ? 1320 : 1760, velocity: 0.06, ring: 0.22)
    }

    func strike(frequency f: Double, velocity v: Double, ring d: Double) {
        guard isOn else { return }
        for (ratio, mix) in [(1.0, 1.0), (2.76, 0.35), (5.4, 0.12)] {
            synth.play(frequency: f * ratio, delay: 0, peak: v * mix, attack: 0.002, decay: d, stop: d + 0.02)
        }
    }

    private func thump(frequency: Double, peak: Double, decay: Double) {
        synth.play(frequency: frequency, delay: 0, peak: peak * 0.5, attack: 0.002, decay: decay, stop: decay + 0.02)
        synth.play(frequency: frequency * 1.5, delay: 0, peak: peak * 0.2, attack: 0.002, decay: decay * 0.7, stop: decay)
    }

    private func clap(peak: Double) {
        for f in [1500.0, 1900, 2350, 2900] {
            synth.play(frequency: f, delay: 0, peak: peak * 0.12, attack: 0.001, decay: 0.06, stop: 0.08)
        }
    }
}
