//
//  Adornments.swift
//  Natyarambha
//
//  Pure rules for the Profile: the four pillars, the 18 adornments the dancer
//  wears, the title ladder and the achievements. No UI, no storage.
//

import Foundation

/// The four pillars of the app, in the order the Profile lists them.
nonisolated enum Pillar: String, CaseIterable, Sendable {
    case adavu = "a"
    case mudra = "m"
    case taal = "t"
    case theory = "h"

    var title: String {
        switch self {
        case .adavu: "Adavus"
        case .mudra: "Mudras"
        case .taal: "Taal"
        case .theory: "Theory"
        }
    }

    /// Where on the dancer this pillar's adornments sit.
    var bodyArea: String {
        switch self {
        case .adavu: "Feet and costume"
        case .mudra: "Hands and arms"
        case .taal: "Ears and neck"
        case .theory: "Head and face"
        }
    }

    var icon: AppIconKind {
        switch self {
        case .adavu: .feet
        case .mudra: .hand
        case .taal: .music
        case .theory: .book
        }
    }
}

nonisolated struct Adornment: Identifiable, Hashable, Sendable {
    let id: String
    let pillar: Pillar
    /// Tamil name.
    let name: String
    let english: String
    /// Body area.
    let area: String
}

/// How far a learner is in one pillar.
nonisolated struct PillarProgress: Sendable {
    let done: Int
    let total: Int
    /// "adavus practised"
    let unit: String
    /// "adavu"
    let singular: String

    var fraction: Double { total > 0 ? Double(done) / Double(total) : 0 }
}

nonisolated struct NextAdornment: Sendable {
    let adornment: Adornment
    /// How many more items unlock it.
    let need: Int
}

nonisolated struct AdornmentStatus: Sendable {
    let earned: Set<String>
    let next: [Pillar: NextAdornment]
}

nonisolated enum AdornmentRules {
    static let all: [Adornment] = [
        Adornment(id: "a1", pillar: .adavu, name: "Salangai", english: "Ankle bells", area: "Feet"),
        Adornment(id: "a2", pillar: .adavu, name: "Alta on the feet", english: "Red-edged soles", area: "Feet"),
        Adornment(id: "a3", pillar: .adavu, name: "Oddiyanam", english: "Waist belt", area: "Waist"),
        Adornment(id: "a4", pillar: .adavu, name: "Pattu costume", english: "Silk with a zari border", area: "Body"),
        Adornment(id: "a5", pillar: .adavu, name: "Pleated fan", english: "Opens in araimandi", area: "Costume"),
        Adornment(id: "m1", pillar: .mudra, name: "Alta on the hands", english: "Red fingertips", area: "Hands"),
        Adornment(id: "m2", pillar: .mudra, name: "Valaiyal", english: "Bangles", area: "Wrists"),
        Adornment(id: "m3", pillar: .mudra, name: "Vanki", english: "Armlets", area: "Arms"),
        Adornment(id: "m4", pillar: .mudra, name: "Mothiram", english: "Rings", area: "Fingers"),
        Adornment(id: "t1", pillar: .taal, name: "Jimikki", english: "Bell earrings", area: "Ears"),
        Adornment(id: "t2", pillar: .taal, name: "Mattal", english: "Ear chains", area: "Ears"),
        Adornment(id: "t3", pillar: .taal, name: "Addigai", english: "Choker", area: "Neck"),
        Adornment(id: "t4", pillar: .taal, name: "Malai", english: "Long necklace", area: "Neck"),
        Adornment(id: "h1", pillar: .theory, name: "Nethi chutti", english: "Forehead ornament", area: "Head"),
        Adornment(id: "h2", pillar: .theory, name: "Surya and Chandra", english: "Sun and moon", area: "Hair"),
        Adornment(id: "h3", pillar: .theory, name: "Kajal and bindi", english: "The face of abhinaya", area: "Face"),
        Adornment(id: "h4", pillar: .theory, name: "Mookuthi", english: "Nose ring", area: "Face"),
        Adornment(id: "h5", pillar: .theory, name: "Malli poo", english: "Jasmine in the hair", area: "Hair")
    ]

    static func adornments(of pillar: Pillar) -> [Adornment] {
        all.filter { $0.pillar == pillar }
    }

    /// Adornments unlocked by progress. `previewFraction` overrides every
    /// pillar's fraction (the Adornments page demo slider).
    static func evaluate(_ progress: [Pillar: PillarProgress], previewFraction: Double? = nil) -> AdornmentStatus {
        var earned = Set<String>()
        var next: [Pillar: NextAdornment] = [:]
        for pillar in Pillar.allCases {
            let list = adornments(of: pillar)
            guard let p = progress[pillar] else { continue }
            let fraction = previewFraction ?? p.fraction
            let count = min(list.count, Int(floor(fraction * Double(list.count) + 1e-9)))
            list.prefix(count).forEach { earned.insert($0.id) }
            if count < list.count {
                let need = max(1, Int(ceil(Double(count + 1) / Double(list.count) * Double(p.total))) - p.done)
                next[pillar] = NextAdornment(adornment: list[count], need: need)
            }
        }
        return AdornmentStatus(earned: earned, next: next)
    }

    /// "3 more adavus"
    static func needText(_ pillar: Pillar, _ next: NextAdornment, _ progress: [Pillar: PillarProgress], preview: Bool) -> String {
        if preview { return "Keep going" }
        let one = progress[pillar]?.singular ?? "step"
        return "\(next.need) more \(one)\(next.need > 1 ? "s" : "")"
    }

    /// The dancer caption, e.g. "Next: Jimikki · 2 more rhythms in Taal".
    static func nextLine(_ status: AdornmentStatus, _ progress: [Pillar: PillarProgress], preview: Bool) -> String {
        if status.earned.count == all.count { return "Every adornment is on. Take a bow." }
        let order: [Pillar] = [.theory, .adavu, .mudra, .taal]
        let candidates = order.filter { status.next[$0] != nil }
        guard let pillar = candidates.min(by: { lhs, rhs in
            ratio(status.next[lhs], progress[lhs]) < ratio(status.next[rhs], progress[rhs])
        }), let next = status.next[pillar] else { return "" }
        return "Next: \(next.adornment.name) · \(needText(pillar, next, progress, preview: preview)) in \(pillar.title)"
    }

    private static func ratio(_ next: NextAdornment?, _ progress: PillarProgress?) -> Double {
        guard let next, let progress, progress.total > 0 else { return .infinity }
        return Double(next.need) / Double(progress.total)
    }
}

// MARK: - Titles

nonisolated struct DancerTitle: Sendable {
    let minimum: Int
    let name: String
    let gloss: String

    static let ladder = [
        DancerTitle(minimum: 0, name: "Shishya", gloss: "student"),
        DancerTitle(minimum: 4, name: "Abhyasi", gloss: "practitioner"),
        DancerTitle(minimum: 9, name: "Nartaki", gloss: "dancer"),
        DancerTitle(minimum: 14, name: "Kalakari", gloss: "artist"),
        DancerTitle(minimum: 18, name: "Ready for arangetram", gloss: "")
    ]

    static func title(forAdornments count: Int) -> DancerTitle {
        ladder.last { count >= $0.minimum } ?? ladder[0]
    }
}

// MARK: - Achievements

nonisolated struct Achievement: Identifiable, Hashable, Sendable {
    let name: String
    let detail: String
    let icon: AppIconKind
    let value: Int
    let target: Int

    var id: String { name }
    var isEarned: Bool { value >= target }
    var progressText: String { isEarned ? "Earned" : "\(value) of \(target)" }
}

nonisolated struct AchievementInputs: Sendable {
    var adavusPractised = 0
    var mudrasLearned = 0
    var mudraTotal = 52
    var jatisPlayed = 0
    var talasPlayed = 0
    var partsFinished = 0
    var testsPassed = 0
    var streak = 0
    var adornmentsWorn = 0
}

nonisolated enum AchievementRules {
    static func all(_ x: AchievementInputs) -> [Achievement] {
        [
            Achievement(name: "First steps", detail: "Record your first adavu", icon: .bolt, value: min(1, x.adavusPractised), target: 1),
            Achievement(name: "All twelve", detail: "Practise every adavu", icon: .grid, value: x.adavusPractised, target: 12),
            Achievement(name: "Hasta beginner", detail: "Learn 5 mudras", icon: .hand, value: min(5, x.mudrasLearned), target: 5),
            Achievement(name: "Every hasta", detail: "Learn all \(x.mudraTotal) mudras", icon: .spark, value: x.mudrasLearned, target: x.mudraTotal),
            Achievement(name: "Laya keeper", detail: "Play all 5 jatis", icon: .music, value: x.jatisPlayed, target: 5),
            Achievement(name: "Sapta tala", detail: "Play all 7 talas", icon: .clock, value: x.talasPlayed, target: 7),
            Achievement(name: "Scholar", detail: "Finish a Theory part", icon: .book, value: min(1, x.partsFinished), target: 1),
            Achievement(name: "Test passed", detail: "Pass any test", icon: .check, value: min(1, x.testsPassed), target: 1),
            Achievement(name: "Lamp lit", detail: "Practise 7 days in a row", icon: .lamp, value: min(7, x.streak), target: 7),
            Achievement(name: "Arangetram", detail: "Wear every adornment", icon: .trophy, value: x.adornmentsWorn, target: AdornmentRules.all.count)
        ]
    }
}
