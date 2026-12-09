//
//  TaalCatalog.swift
//  Natyarambha
//
//  The rhythm vocabulary of the Taal flow: five jatis, seven talas (35 when
//  set in every jati), and the patterns the wheel and syllable lane show.
//

import Foundation

/// A jati: how many counts make one laghu.
nonisolated struct TaalJati: Identifiable, Hashable, Sendable {
    let name: String
    let beats: Int
    /// Solkattu syllables, one per count.
    let syllables: [String]
    var id: String { name }
}

/// One limb of a tala.
nonisolated enum Anga: Character, Sendable {
    case laghu = "L"
    case drutam = "D"
    case anudrutam = "U"

    /// Notation glyph.
    var glyph: String {
        switch self {
        case .laghu: "I"
        case .drutam: "O"
        case .anudrutam: "U"
        }
    }

    var name: String {
        switch self {
        case .laghu: "Laghu"
        case .drutam: "Drutam"
        case .anudrutam: "Anudrutam"
        }
    }

    /// Number of counts the limb takes in a jati of `jati` beats.
    func length(jati: Int) -> Int {
        switch self {
        case .laghu: jati
        case .drutam: 2
        case .anudrutam: 1
        }
    }
}

/// One of the seven Sapta Tala families.
nonisolated struct TaalTala: Identifiable, Hashable, Sendable {
    let name: String
    let angas: [Anga]
    var id: String { name }

    var notation: String { angas.map(\.glyph).joined(separator: " ") }

    func counts(jati: TaalJati) -> Int {
        angas.reduce(0) { $0 + $1.length(jati: jati.beats) }
    }
}

/// What the hands do on a count.
nonisolated enum BeatAction: Sendable {
    case clap, finger, wave

    var label: String {
        switch self {
        case .clap: "Clap"
        case .finger: "Finger"
        case .wave: "Wave"
        }
    }
}

nonisolated struct TaalBeat: Identifiable, Sendable {
    let id: Int
    let action: BeatAction
    /// 1-based count shown inside the bead.
    var label: Int { id + 1 }
}

/// Everything the wheel and the lane need to draw one tala.
nonisolated struct TaalPattern: Sendable {
    /// Hand beats around the wheel.
    var beats: [TaalBeat]
    /// Bead indices that begin a new anga (a divider is drawn before them).
    var separators: [Int] = []
    /// Syllables the beats' words are taken from, in order.
    var syllables: [String]
}

/// One beat in the lane: its hand action and the words said on it.
nonisolated struct TaalLaneBeat: Identifiable, Sendable {
    let id: Int
    let action: BeatAction
    /// "Clap", "Finger 2", "Wave".
    let label: String
    let words: [String]
}

/// The kalam lane: each beat holds `wordsPerBeat` words.
nonisolated struct TaalWords: Sendable {
    let wordsPerBeat: Int
    let beats: [TaalLaneBeat]
}

nonisolated enum TaalCatalog {
    static let jatis: [TaalJati] = [
        TaalJati(name: "Tishra", beats: 3, syllables: ["Ta", "Ki", "Ta"]),
        TaalJati(name: "Chatushra", beats: 4, syllables: ["Ta", "Ka", "Di", "Mi"]),
        TaalJati(name: "Khanda", beats: 5, syllables: ["Ta", "Ka", "Ta", "Ki", "Ta"]),
        TaalJati(name: "Mishra", beats: 7, syllables: ["Ta", "Ki", "Ta", "Ta", "Ka", "Di", "Mi"]),
        TaalJati(name: "Sankirna", beats: 9, syllables: ["Ta", "Ka", "Di", "Mi", "Ta", "Ka", "Ta", "Ki", "Ta"])
    ]

    static let talas: [TaalTala] = [
        TaalTala(name: "Dhruva", angas: [.laghu, .drutam, .laghu, .laghu]),
        TaalTala(name: "Matya", angas: [.laghu, .drutam, .laghu]),
        TaalTala(name: "Rupaka", angas: [.drutam, .laghu]),
        TaalTala(name: "Jhampa", angas: [.laghu, .anudrutam, .drutam]),
        TaalTala(name: "Triputa", angas: [.laghu, .drutam, .drutam]),
        TaalTala(name: "Ata", angas: [.laghu, .laghu, .drutam, .drutam]),
        TaalTala(name: "Eka", angas: [.laghu])
    ]

    /// Index of Chatushra Triputa, which is Adi tala.
    static let adiTala = 4
    static let adiJati = 1

    /// Kalams: words said on each beat, their names and spoken descriptions.
    static let speedMultipliers = [1, 2, 4]
    static let speedLabels = ["Vilambita", "Madhya", "Druta"]
    static let speedNames = [
        "Vilambita, slow: one word on each beat",
        "Madhya, medium: two words on each beat",
        "Druta, fast: four words on each beat"
    ]

    /// One clock: the hand beat is steady; the words split each beat into 1, 2 or 4.
    static let beatMilliseconds = 1000.0

    // MARK: Patterns

    /// One laghu: a clap, then finger counts.
    static func jatiPattern(_ jati: TaalJati) -> TaalPattern {
        TaalPattern(
            beats: (0..<jati.beats).map { TaalBeat(id: $0, action: $0 == 0 ? .clap : .finger) },
            syllables: jati.syllables
        )
    }

    /// A tala set in a jati, limb by limb.
    static func talaPattern(_ tala: TaalTala, jati: TaalJati) -> TaalPattern {
        var beats: [TaalBeat] = []
        var separators: [Int] = []
        var syllables: [String] = []
        for anga in tala.angas {
            separators.append(beats.count)
            beats.append(TaalBeat(id: beats.count, action: .clap))
            switch anga {
            case .laghu:
                for _ in 1..<jati.beats { beats.append(TaalBeat(id: beats.count, action: .finger)) }
                syllables += jati.syllables
            case .drutam:
                beats.append(TaalBeat(id: beats.count, action: .wave))
                syllables += ["Ta", "Ka"]
            case .anudrutam:
                syllables += ["Ta"]
            }
        }
        return TaalPattern(beats: beats, separators: separators, syllables: syllables)
    }

    /// Nadai: the jati's beats, each split by the nadai's syllables.
    static func nadaiPattern(jati: TaalJati, nadai: TaalJati) -> TaalPattern {
        TaalPattern(beats: jatiPattern(jati).beats, syllables: nadai.syllables)
    }

    /// Words for each beat: beat `i` says syllables `i*r ..< i*r + r` of the
    /// pattern, looping. Fingers are counted from the last clap.
    static func words(for pattern: TaalPattern, wordsPerBeat r: Int) -> TaalWords {
        let base = pattern.syllables
        var lastClap = 0
        let beats = pattern.beats.map { beat -> TaalLaneBeat in
            if beat.action == .clap { lastClap = beat.id }
            let label: String
            switch beat.action {
            case .clap: label = "Clap"
            case .wave: label = "Wave"
            case .finger: label = "Finger \(beat.id - lastClap)"
            }
            let words = base.isEmpty ? [] : (0..<r).map { base[(beat.id * r + $0) % base.count] }
            return TaalLaneBeat(id: beat.id, action: beat.action, label: label, words: words)
        }
        return TaalWords(wordsPerBeat: r, beats: beats)
    }
}

/// What is chosen on the Taal screens.
nonisolated struct TaalSelection: Equatable, Sendable {
    var jati = 1
    var tala = TaalCatalog.adiTala
    var nadai = 0
    var speed = 0
}
