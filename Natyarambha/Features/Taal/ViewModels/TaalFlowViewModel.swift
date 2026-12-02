//
//  TaalFlowViewModel.swift
//  Natyarambha
//
//  State of the Taal flow and its player. Two clocks run from one start
//  time: the stomp clock is fixed at the recording's 1× pace per count, the bowl clock follows
//  the speed segment (1×, 2×, 4×).
//

import SwiftUI
import Observation

@Observable
final class TaalFlowViewModel {
    var selection = TaalSelection()

    /// Screen whose Play button is running, if any.
    private(set) var playing: TaalRoute?
    /// Bead lit on the wheel.
    private(set) var stompIndex: Int?
    /// Stomps since Play, so the sweeper keeps turning.
    private(set) var stompCount = 0
    /// Syllable lit in the lane; earlier ones are "done".
    private(set) var bowlIndex: Int?
    /// Nadai only: which avartan the lane is showing.
    private(set) var avartan = 0

    private weak var navigator: TaalNavigating?
    private let progress: ProgressStore
    private let sheets: SheetCenter
    private let sound: RhythmSoundPlaying
    private let haptics: HapticPlaying

    private var clock = Clock()
    private var task: Task<Void, Never>?

    private struct Clock {
        var start = Date()
        /// Bowl position at the last speed change, and when that was (ms).
        var basePosition = 0.0
        var changedAt = 0.0
        var multiplier = 1.0
        var lastStomp = -1
        var lastBowl = -1
    }

    init(navigator: TaalNavigating, progress: ProgressStore, sheets: SheetCenter,
         sound: RhythmSoundPlaying, haptics: HapticPlaying) {
        self.navigator = navigator
        self.progress = progress
        self.sheets = sheets
        self.sound = sound
        self.haptics = haptics
    }

    // MARK: Derived

    var jati: TaalJati { TaalCatalog.jatis[selection.jati] }
    var tala: TaalTala { TaalCatalog.talas[selection.tala] }
    var nadai: TaalJati { TaalCatalog.jatis[selection.nadai] }
    var speedMultiplier: Int { TaalCatalog.speedMultipliers[selection.speed] }

    var avartanTotal: Int {
        TaalCatalog.avartanCount(jati: jati, nadai: nadai, speed: speedMultiplier)
    }

    /// The wheel's pattern for a screen. The lane differs for Nadai while playing.
    func pattern(for route: TaalRoute) -> TaalPattern {
        switch route {
        case .saptaTala: TaalCatalog.talaPattern(tala, jati: jati)
        case .nadai: TaalCatalog.nadaiPattern(jati: jati, nadai: nadai, speed: speedMultiplier, avartan: avartan)
        default: TaalCatalog.jatiPattern(jati)
        }
    }

    func isPlaying(_ route: TaalRoute) -> Bool { playing == route }

    /// Line under the title.
    func subtitle(for route: TaalRoute) -> String {
        switch route {
        case .saptaTala:
            return tala.angas.map { "\($0.name) \($0.length(jati: jati.beats))" }.joined(separator: " · ")
        case .nadai:
            let r = speedMultiplier
            return "\(jati.beats) stomps · \(r) note\(r > 1 ? "s" : "") on each stomp"
        default:
            return "Clap, then \(jati.beats - 1) finger counts"
        }
    }

    var isAdi: Bool { selection.jati == TaalCatalog.adiJati && selection.tala == TaalCatalog.adiTala }

    // MARK: Navigation

    func open(_ route: TaalRoute) {
        navigator?.pushTaal(route)
    }

    func back() {
        stop()
        navigator?.popTaal()
    }

    // MARK: Selection

    func selectJati(_ index: Int) { change { selection.jati = index } }
    func selectTala(_ index: Int) { change { selection.tala = index } }
    func selectNadai(_ index: Int) { change { selection.nadai = index } }

    /// A picker change rings a bowl and restarts playback if it was running.
    private func change(_ update: () -> Void) {
        sound.strike(frequency: 1500, velocity: 0.1, ring: 0.2)
        haptics.tick()
        let route = playing
        stop()
        update()
        if let route { start(route) }
    }

    func selectSpeed(_ index: Int) {
        selection.speed = index
        haptics.tick()
        guard let route = playing else { return }
        if route == .nadai {
            stop()
            start(.nadai)
        } else {
            // Re-base the bowl clock so the lane does not jump.
            let elapsed = Date().timeIntervalSince(clock.start) * 1000
            clock.basePosition += (elapsed - clock.changedAt) * clock.multiplier / TaalCatalog.stompMilliseconds
            clock.changedAt = elapsed
            clock.multiplier = Double(speedMultiplier)
        }
    }

    /// Strikes a bead from the wheel.
    func tapBead(_ action: BeatAction) {
        sound.stomp(action)
    }

    /// Landing medallion: ring the bowl, then open the screen.
    func strikeMedallion(frequency: Double, then route: TaalRoute) {
        sound.strike(frequency: frequency, velocity: 0.3, ring: 1.8)
        sound.strike(frequency: frequency * 1.5, velocity: 0.12, ring: 1.2)
        haptics.tap()
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(460))
            self?.open(route)
        }
    }

    // MARK: Player

    func togglePlay(_ route: TaalRoute) {
        if isPlaying(route) { stop() } else { start(route) }
    }

    func start(_ route: TaalRoute) {
        stop()
        playing = route
        avartan = 0
        let key: String
        switch route {
        case .saptaTala: key = "t\(selection.tala)"
        case .nadai: key = "n\(selection.nadai)"
        default: key = "j\(selection.jati)"
        }
        progress.markTaalSeen(key)

        clock = Clock(start: Date(), multiplier: Double(speedMultiplier))
        task = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick(route)
                try? await Task.sleep(for: .milliseconds(8))
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        playing = nil
        stompIndex = nil
        bowlIndex = nil
        stompCount = 0
        avartan = 0
    }

    private func tick(_ route: TaalRoute) {
        guard playing == route else { return }
        let stompMs = TaalCatalog.stompMilliseconds
        let elapsed = Date().timeIntervalSince(clock.start) * 1000
        let stompStep = Int(elapsed / stompMs)
        let bowlStep = Int(floor(clock.basePosition + (elapsed - clock.changedAt) * clock.multiplier / stompMs))
        let pattern = pattern(for: route)
        let count = pattern.beats.count
        guard count > 0 else { return }

        // Stomp clock: fixed, never scaled.
        if stompStep != clock.lastStomp {
            clock.lastStomp = stompStep
            let index = stompStep % count
            stompIndex = index
            stompCount = stompStep
            sound.stomp(pattern.beats[index].action)
        }

        // Bowl clock: follows the speed segment.
        if bowlStep != clock.lastBowl {
            clock.lastBowl = bowlStep
            let lane: Int
            if route == .nadai {
                let perCycle = count * speedMultiplier
                let cycle = (bowlStep / perCycle) % avartanTotal
                lane = bowlStep % perCycle
                if cycle != avartan { avartan = cycle }
                sound.bowl(accent: lane % speedMultiplier == 0)
            } else {
                let size = pattern.syllables.count
                lane = ((bowlStep % size) + size) % size
                if !voiceSyllable(pattern.syllables[lane], route: route) {
                    sound.bowl(accent: pattern.accents.contains(lane))
                }
            }
            bowlIndex = lane
        }
    }

    /// Jati screen in Chatushra: speaks the lit syllable with the recorded
    /// voice. Uses a speed-specific clip when bundled (e.g. "chatushra_2x_ta"),
    /// otherwise the 1× clip ("chatushra_ta"). Returns false to fall back to the bowl.
    private func voiceSyllable(_ syllable: String, route: TaalRoute) -> Bool {
        guard route == .jati, jati.name == "Chatushra" else { return false }
        let name = syllable.lowercased()
        if speedMultiplier > 1, sound.voice("chatushra_\(speedMultiplier)x_\(name)") { return true }
        return sound.voice("chatushra_\(name)")
    }
}

// MARK: - Sheets

extension TaalFlowViewModel {
    func showAbout() {
        sheets.present("About Taalam") { TaalInfoSheet() }
    }

    func showVideo(for route: TaalRoute) {
        stop()
        let title: String
        switch route {
        case .saptaTala: title = "Sapta Tala · \(jati.name) \(tala.name)"
        case .nadai: title = "Nadai · \(nadai.name)"
        default: title = "Jati · \(jati.name)"
        }
        sheets.present(title) { TaalVideoSheet(title: title) }
    }

    /// The 35 talas: aksharas in one cycle for each tala in each jati.
    func showGrid() {
        stop()
        sheets.present("The 35 talas") {
            TaalGridSheet(selected: selection) { [weak self] tala, jati in
                guard let self else { return }
                self.sheets.dismiss()
                self.selection.tala = tala
                self.selection.jati = jati
            }
        }
    }
}
