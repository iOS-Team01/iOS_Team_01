//
//  AdavuAttempt.swift
//  Natyarambha
//

import Foundation

/// A saved practice recording of an adavu variation.
nonisolated struct AdavuAttempt: Hashable, Identifiable, Sendable {
    let id = UUID()
    /// Index of the variation that was recorded.
    let variation: Int
    /// Length of the take in seconds.
    let duration: Int
    let recordedAt: Date

    /// "0:05"
    var durationText: String { String(format: "%d:%02d", duration / 60, duration % 60) }

    /// "3:41 PM"
    var timeText: String { recordedAt.formatted(date: .omitted, time: .shortened) }
}
