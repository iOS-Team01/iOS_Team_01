//
//  RhythmSoundService.swift
//  Natyarambha
//
//  Taal sounds: a steady stomp ("tuck": thump plus clap) and singing-bowl
//  strikes, built from the same additive synth as the UI sounds. The
//  prototype's noise clap and pitch-dropping thump are approximated with
//  short inharmonic partials.
//

import Foundation

protocol RhythmSoundPlaying {
    /// Steady stomp for a hand action.
    func stomp(_ action: BeatAction)
    /// Singing-bowl tick on the syllable lane.
    func bowl(accent: Bool)
    /// A struck bowl with a longer ring (medallion tap, picker change).
    func strike(frequency: Double, velocity: Double, ring: Double)
}

final class RhythmSoundService: RhythmSoundPlaying {
    private let synth = ToneSynth()
    private let preferences: AppPreferences?

    init(preferences: AppPreferences? = nil) {
        self.preferences = preferences
    }

    private var isOn: Bool { preferences?.soundsOn ?? true }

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
