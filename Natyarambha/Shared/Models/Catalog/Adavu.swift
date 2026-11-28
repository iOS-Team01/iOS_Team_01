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
}
