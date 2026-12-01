//
//  TheorySession.swift
//  Natyarambha
//
//  Value types for a lesson or test session.
//

import Foundation

/// Which part of the syllabus a quiz covers.
nonisolated enum QuizContext: Sendable {
    case module(TheoryModule)
    case section(TheorySection)
    case part(TheoryPart)
}

/// Marks of one finished test.
nonisolated struct TheoryResult: Sendable {
    struct GroupScore: Sendable {
        var total = 0
        var correct = 0
    }

    let correct: Int
    let wrong: Int
    let skipped: Int
    let percent: Int
    let passed: Bool
    /// Score per question group.
    let groups: [Int: GroupScore]

    /// The group with the lowest score that still has misses.
    var focusGroup: (group: Int, missed: Int, total: Int)? {
        var best: (group: Int, ratio: Double, missed: Int, total: Int)?
        for (group, score) in groups {
            let missed = score.total - score.correct
            guard missed > 0 else { continue }
            let ratio = Double(score.correct) / Double(score.total)
            if best == nil || ratio < best!.ratio || (ratio == best!.ratio && group < best!.group) {
                best = (group, ratio, missed, score.total)
            }
        }
        return best.map { ($0.group, $0.missed, $0.total) }
    }
}

nonisolated enum TheoryFormat {
    /// "07:05"
    static func clock(_ seconds: Double) -> String {
        let t = max(0, Int(seconds.rounded()))
        return String(format: "%02d:%02d", t / 60, t % 60)
    }
}

/// Entry in the hub search results.
nonisolated struct TheorySearchResults: Sendable {
    var sections: [TheorySection] = []
    var modules: [TheoryModule] = []
    var isEmpty: Bool { sections.isEmpty && modules.isEmpty }
}
