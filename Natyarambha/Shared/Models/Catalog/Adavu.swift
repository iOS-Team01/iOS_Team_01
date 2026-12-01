//
//  Adavu.swift
//  Natyarambha
//

import Foundation

/// One of the foundational adavus (footwork units).
nonisolated struct Adavu: Codable, Hashable, Identifiable, Sendable {
    var id: String { name }
    let name: String
    let description: String
    /// Spoken syllables, e.g. "Tai · Ya · Tai".
    let bols: String
    let variations: [AdavuVariation]
}

nonisolated struct AdavuVariation: Codable, Hashable, Sendable {
    let name: String
    let description: String
    /// Name of the bundled demonstration clip (a data asset), if there is one.
    var video: String?
    /// Data-asset names of the GIFs for each step card, in step order.
    var steps: [String]?
    /// Data-asset name of the music played while recording practice; it is
    /// also mixed into the saved video.
    var practiceAudio: String?
}
