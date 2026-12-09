//
//  TaalFlowViewModel.swift
//  Natyarambha
//
//  State of the Taal flow and its player. One clock: the hand beat stays
//  steady at 1 s, and the words split each beat into 1, 2 or 4 (Vilambita,
//  Madhya, Druta), or into the nadai count on the Nadai screen.
//

import SwiftUI
import Observation

@Observable
final class TaalFlowViewModel {
    var selection = TaalSelection()

    /// Screen whose Play button is running, if any.
    private(set) var playing: TaalRoute?
    /// Beat lit on the wheel and in the lane.
    private(set) var stompIndex: Int?
    /// Beats since Play, so the sweeper keeps turning.
    private(set) var stompCount = 0
    /// Word lit inside the current beat.
    private(set) var wordIndex: Int?

    private weak var navigator: TaalNavigating?
    private let progress: ProgressStore
    private let sheets: SheetCenter
    private let sound: RhythmSoundPlaying
    private let haptics: HapticPlaying

    private var clock = Clock()
    private var task: Task<Void, Never>?

    private struct Clock {
        var start = Date()
        var lastBeat = -1
        var lastWord = -1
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

    /// The wheel's pattern for a screen.
    func pattern(for route: TaalRoute) -> TaalPattern {
        switch route {
        case .saptaTala: TaalCatalog.talaPattern(tala, jati: jati)
        case .nadai: TaalCatalog.nadaiPattern(jati: jati, nadai: nadai)
        default: TaalCatalog.jatiPattern(jati)
        }
    }

    /// Words said on each beat: the kalam's 1, 2 or 4, or the nadai count.
    func wordsPerBeat(for route: TaalRoute) -> Int {
        route == .nadai ? nadai.beats : speedMultiplier
    }

    func words(for route: TaalRoute) -> TaalWords {
        TaalCatalog.words(for: pattern(for: route), wordsPerBeat: wordsPerBeat(for: route))
    }

    func isPlaying(_ route: TaalRoute) -> Bool { playing == route }

    /// Line under the title.
    func subtitle(for route: TaalRoute) -> String {
        switch route {
        case .saptaTala:
            return tala.angas.map { "\($0.name) \($0.length(jati: jati.beats))" }.joined(separator: " · ")
        case .nadai:
            return "\(jati.beats) beats in the cycle · \(nadai.beats) syllables inside each beat"
        default:
            let fingers = jati.beats - 1
            return "Clap on beat 1, then count \(fingers) finger\(fingers > 1 ? "s" : "")"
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

    /// A kalam change restarts Jati or Sapta Tala from the first beat.
    func selectSpeed(_ index: Int) {
        selection.speed = index
        haptics.tick()
        let route = playing
        stop()
        if let route, route != .nadai { start(route) }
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
        let key: String
        switch route {
        case .saptaTala: key = "t\(selection.tala)"
        case .nadai: key = "n\(selection.nadai)"
        default: key = "j\(selection.jati)"
        }
        progress.markTaalSeen(key)

        clock = Clock(start: Date())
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
        wordIndex = nil
        stompCount = 0
    }

    private func tick(_ route: TaalRoute) {
        guard playing == route else { return }
        let pattern = pattern(for: route)
        let count = pattern.beats.count
        guard count > 0 else { return }
        let r = wordsPerBeat(for: route)
        let position = Date().timeIntervalSince(clock.start) * 1000 / TaalCatalog.beatMilliseconds
        let beat = Int(position)
        let word = min(r - 1, Int((position - Double(beat)) * Double(r)))

        if beat != clock.lastBeat {
            clock.lastBeat = beat
            let index = beat % count
            stompIndex = index
            stompCount = beat
            sound.stomp(pattern.beats[index].action)
        }

        // Words inside the beat; the first rides on the stomp, the rest ring softly.
        if beat * r + word != clock.lastWord {
            clock.lastWord = beat * r + word
            wordIndex = word
            if word > 0 { sound.strike(frequency: 1760, velocity: 0.05, ring: 0.18) }
        }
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
