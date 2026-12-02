//
//  RecordingsRoute.swift
//  Natyarambha
//

import Foundation

/// Screens for watching recorded adavu practice.
nonisolated enum RecordingsRoute: Hashable, Sendable {
    /// Every recording, optionally starting filtered to one adavu.
    case library
    /// Full-screen player opened on one recording.
    case player(UUID)
}

/// What the Recordings flow needs from app navigation.
protocol RecordingsNavigating: AnyObject {
    func pushRecordings(_ route: RecordingsRoute)
    func popRecordings()
    /// Closes the recordings and opens the Adavu ring in Practice mode.
    func practiceAdavus()
}

/// One saved take, with the names needed to show it.
nonisolated struct RecordingItem: Identifiable, Hashable, Sendable {
    let attempt: AdavuAttempt
    let adavu: Int
    let adavuName: String
    let variationName: String
    /// 1-based attempt number within its adavu.
    let number: Int

    var id: UUID { attempt.id }
    var title: String { attempt.displayTitle }
    /// Group key: one adavu variation.
    var groupID: String { "\(adavu)-\(attempt.variation)" }
}

/// The saved takes of one adavu variation.
nonisolated struct RecordingGroup: Identifiable, Sendable {
    let adavu: Int
    let variation: Int
    /// "Tatta Adavu · Variation 1"
    let title: String
    let items: [RecordingItem]

    var id: String { "\(adavu)-\(variation)" }
    var isFull: Bool { items.count >= RecordingPolicy.maxPerVariation }
    var countText: String { "\(items.count) of \(RecordingPolicy.maxPerVariation) saved" }
}
