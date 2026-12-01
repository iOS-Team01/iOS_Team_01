//
//  RecordingPolicy.swift
//  Natyarambha
//

import Foundation

/// Limits on saved practice recordings, so storage stays modest.
nonisolated enum RecordingPolicy {
    /// Takes kept per adavu variation.
    static let maxPerVariation = 5

    static let limitMessage = "Limit reached for this variation. Delete a recording to save a new one."
}
