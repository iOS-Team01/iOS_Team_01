//
//  HomeSection.swift
//  Natyarambha
//

import Foundation

/// A pillar shown as a bell on the Home rope.
nonisolated struct HomeSection: Hashable, Sendable {
    let title: String
    let subtitle: String

    static let all: [HomeSection] = [
        HomeSection(title: "Adavus", subtitle: "Footwork foundations"),
        HomeSection(title: "Mudras", subtitle: "Hand gestures"),
        HomeSection(title: "Taal", subtitle: "Rhythm cycles"),
        HomeSection(title: "Theory", subtitle: "Concepts and history")
    ]
}
