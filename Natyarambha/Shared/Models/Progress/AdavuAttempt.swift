//
//  AdavuAttempt.swift
//  Natyarambha
//

import Foundation

/// A saved practice recording of an adavu variation.
nonisolated struct AdavuAttempt: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    /// Index of the variation that was recorded.
    let variation: Int
    /// Length of the take in seconds.
    let duration: Int
    let recordedAt: Date
    /// The video in `RecordingStore`, if one was captured.
    var fileName: String?
    /// Name the learner gave the take (optional so older saves still load).
    var title: String?
    /// Practice music was mixed into the video.
    var withMusic: Bool?

    /// The learner's name for the take, or one from the time it was recorded.
    var displayTitle: String {
        if let title, !title.trimmingCharacters(in: .whitespaces).isEmpty { return title }
        switch Calendar.current.component(.hour, from: recordedAt) {
        case 5..<12: return "Morning practice"
        case 12..<17: return "Afternoon practice"
        case 17..<21: return "Evening practice"
        default: return "Night practice"
        }
    }

    var hasMusic: Bool { withMusic ?? false }

    /// "12 Oct · 0:42"
    var shortDetail: String {
        "\(recordedAt.formatted(.dateTime.day().month(.abbreviated))) · \(durationText)"
    }

    /// The recording on this device, or nil if it is missing.
    var videoURL: URL? { fileName.flatMap(RecordingStore.url(for:)) }

    /// "0:05"
    var durationText: String { String(format: "%d:%02d", duration / 60, duration % 60) }

    /// "3:41 PM"
    var timeText: String { recordedAt.formatted(date: .omitted, time: .shortened) }
}
