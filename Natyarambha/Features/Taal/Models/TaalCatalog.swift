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
    /// Stomp beads around the wheel.
    var beats: [TaalBeat]
    /// Bead indices that begin a new anga (a divider is drawn before them).
    var separators: [Int] = []
    /// Syllables per group in the lane.
    var groupWidths: [Int]
    var syllables: [String]
    /// Syllable indices that carry the accent sound.
    var accents: Set<Int> = [0]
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

    /// Bowl speed multipliers, labels and spoken names.
    static let speedMultipliers = [1, 2, 4]
    static let speedLabels = ["1×", "2×", "4×"]
    static let speedNames = ["Normal speed", "Double speed", "Four times speed"]

    /// The stomp clock is fixed; only the bowl lane follows the speed segment.
    /// Matches the 1× Chatushra recitation recording, where syllables fall
    /// about 1.594 s apart (onsets 0.28 s → 11.44 s over 7 gaps). 2× and 4×
    /// divide this by the speed multiplier.
    static let stompMilliseconds = 1594.0

    // MARK: Patterns

    /// One laghu: a clap, then finger counts.
    static func jatiPattern(_ jati: TaalJati) -> TaalPattern {
        TaalPattern(
            beats: (0..<jati.beats).map { TaalBeat(id: $0, action: $0 == 0 ? .clap : .finger) },
            groupWidths: [jati.beats],
            syllables: jati.syllables
        )
    }

    /// A tala set in a jati, limb by limb.
    static func talaPattern(_ tala: TaalTala, jati: TaalJati) -> TaalPattern {
        var beats: [TaalBeat] = []
        var separators: [Int] = []
        var widths: [Int] = []
        var syllables: [String] = []
        var accents: Set<Int> = []
        for anga in tala.angas {
            separators.append(beats.count)
            accents.insert(syllables.count)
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
            widths.append(anga.length(jati: jati.beats))
        }
        return TaalPattern(beats: beats, separators: separators, groupWidths: widths, syllables: syllables, accents: accents)
    }

    /// Nadai: `nadai` syllables run on in a loop, `speed` multiplier per stomp.
    static func nadaiPattern(jati: TaalJati, nadai: TaalJati, speed: Int, avartan: Int) -> TaalPattern {
        TaalPattern(
            beats: jatiPattern(jati).beats,
            groupWidths: Array(repeating: speed, count: jati.beats),
            syllables: nadaiSyllables(jati: jati, nadai: nadai, speed: speed, avartan: avartan)
        )
    }

    static func nadaiSyllables(jati: TaalJati, nadai: TaalJati, speed: Int, avartan: Int) -> [String] {
        let perCycle = jati.beats * speed
        return (0..<perCycle).map { nadai.syllables[(avartan * perCycle + $0) % nadai.beats] }
    }

    /// Avartans until the nadai loop lines up with the beat again.
    static func avartanCount(jati: TaalJati, nadai: TaalJati, speed: Int) -> Int {
        let perCycle = jati.beats * speed
        return lcm(perCycle, nadai.beats) / perCycle
    }

    private static func gcd(_ a: Int, _ b: Int) -> Int { b == 0 ? a : gcd(b, a % b) }
    private static func lcm(_ a: Int, _ b: Int) -> Int { a / gcd(a, b) * b }
}

/// What is chosen on the Taal screens.
nonisolated struct TaalSelection: Equatable, Sendable {
    var jati = 1
    var tala = TaalCatalog.adiTala
    var nadai = 0
    var speed = 0
}
