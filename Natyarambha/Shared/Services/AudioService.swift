//
//  AudioService.swift
//  Natyarambha
//
//  UI sounds synthesised the same way as the prototype's Web Audio code:
//  a ghungroo jingle (bright sine partials with fast decays) and a
//  three-note chime for completions.
//

import AVFoundation
import os

protocol SoundPlaying {
    /// Ghungroo jingle; `velocity` is 0...1.
    func jingle(velocity: Double)
    /// Lesson / practice completion chime.
    func chime()
}

final class AudioService: SoundPlaying {
    private let synth = ToneSynth()
    private let preferences: AppPreferences?

    init(preferences: AppPreferences? = nil) {
        self.preferences = preferences
    }

    private var isOn: Bool { preferences?.soundsOn ?? true }

    func jingle(velocity v: Double) {
        guard isOn else { return }
        let count = 2 + Int((v * 4).rounded())
        var delay = 0.0
        for _ in 0..<count {
            delay += 0.011 + Double.random(in: 0..<0.02)
            let f = 2500 + Double.random(in: 0..<1700)
            let g0 = 0.03 + 0.06 * v * Double.random(in: 0..<1) + 0.012
            for (j, ratio) in [1, 2.41, 3.97, 5.62].enumerated() {
                synth.play(
                    frequency: f * ratio * (1 + Double.random(in: 0..<0.01)),
                    delay: delay,
                    peak: g0 / (1 + Double(j) * 1.1),
                    attack: 0.002,
                    decay: max(0.05, 0.17 + Double.random(in: 0..<0.15) - Double(j) * 0.03),
                    stop: 0.36
                )
            }
        }
    }

    func chime() {
        guard isOn else { return }
        for (i, f) in [880.0, 1318, 1760].enumerated() {
            synth.play(frequency: f, delay: Double(i) * 0.07, peak: 0.09, attack: 0.01, decay: 1.1, stop: 1.2)
        }
    }
}

/// Minimal additive synth on an `AVAudioSourceNode`. Runs on the audio
/// thread, so it is nonisolated and guards its voice list with a lock.
nonisolated final class ToneSynth: @unchecked Sendable {
    private struct Voice {
        var frequency: Double
        var phase: Double = 0
        var start: Int64
        var peak: Double
        var attack: Double
        var decay: Double
        var stop: Double
    }

    private let engine = AVAudioEngine()
    private var source: AVAudioSourceNode?
    private let state = OSAllocatedUnfairLock(initialState: (voices: [Voice](), time: Int64(0)))
    private var sampleRate: Double = 44_100
    private var started = false
    private let startQueue = DispatchQueue(label: "natyarambha.audio.start", qos: .userInitiated)

    init() {
        let rate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        sampleRate = rate > 0 ? rate : 44_100
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        let sr = sampleRate
        let node = AVAudioSourceNode(format: format) { [state] _, _, frameCount, audioBufferList -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard let out = buffers.first?.mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            state.withLock { s in
                let frames = Int(frameCount)
                for i in 0..<frames {
                    let now = s.time + Int64(i)
                    var sample = 0.0
                    for v in s.voices.indices {
                        let t = Double(now - s.voices[v].start) / sr
                        guard t >= 0, t < s.voices[v].stop else { continue }
                        let voice = s.voices[v]
                        let gain: Double
                        if t < voice.attack {
                            gain = voice.peak * t / voice.attack
                        } else {
                            // Exponential ramp from the peak to 0.0001 at `decay`.
                            let u = min(1, (t - voice.attack) / max(0.001, voice.decay - voice.attack))
                            gain = t > voice.decay ? 0.0001 : voice.peak * pow(0.0001 / voice.peak, u)
                        }
                        sample += sin(s.voices[v].phase) * gain
                        s.voices[v].phase += 2 * .pi * voice.frequency / sr
                    }
                    out[i] = Float(sample)
                }
                for b in buffers.dropFirst() {
                    b.mData?.copyMemory(from: out, byteCount: frames * MemoryLayout<Float>.size)
                }
                s.time += Int64(frames)
                s.voices.removeAll { Double(s.time - $0.start) / sr > $0.stop }
            }
            return noErr
        }
        engine.attach(node)
        do {
            try engine.connectNode(node, to: engine.mainMixerNode, format: format)
            source = node
        } catch {
            return
        }
    }

    func play(frequency: Double, delay: Double, peak: Double, attack: Double, decay: Double, stop: Double) {
        startIfNeeded()
        let offset = Int64(delay * sampleRate)
        state.withLock { s in
            s.voices.append(Voice(frequency: frequency, start: s.time + offset, peak: peak, attack: attack, decay: decay, stop: stop))
        }
    }

    private func startIfNeeded() {
        guard !started, source != nil else { return }
        started = true
        // Activating the session blocks, so keep it off the main thread.
        startQueue.async { [self] in
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.ambient, options: [.mixWithOthers])
            try? session.setActive(true)
            try? engine.start()
        }
    }
}
