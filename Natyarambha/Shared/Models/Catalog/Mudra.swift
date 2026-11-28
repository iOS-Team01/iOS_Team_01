//
//  Mudra.swift
//  Natyarambha
//

import Foundation

/// Asamyukta (single hand) or Samyukta (double hand).
nonisolated struct MudraFamily: Codable, Hashable, Identifiable, Sendable {
    var id: String { key }
    /// "Asamyukta" / "Samyukta".
    let key: String
    /// "Single hand mudras".
    let caption: String
    /// "28 single hand mudras".
    let subtitle: String
    let mudras: [Mudra]

    var isDoubleHand: Bool { key == "Samyukta" }
}

nonisolated struct Mudra: Codable, Hashable, Sendable {
    let name: String
    /// English meaning, e.g. "The flag".
    let meaning: String
    /// Finger code for the placeholder hand art, e.g. "21111x".
    let code: String
    /// Sanskrit shloka from the Abhinaya Darpana (may be empty).
    let shloka: String
    let viniyogas: [Viniyoga]
}

/// One use (application) of a mudra.
nonisolated struct Viniyoga: Codable, Hashable, Sendable {
    let name: String
    /// What it expresses.
    let meaning: String
    /// How it is used in dance.
    let usage: String
}

/// Identifies a mudra across families.
nonisolated struct MudraKey: Hashable, Sendable {
    let family: Int
    let index: Int
}
