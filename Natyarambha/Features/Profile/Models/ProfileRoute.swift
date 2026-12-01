//
//  ProfileRoute.swift
//  Natyarambha
//

import Foundation

/// Screens of the Profile flow, pushed from the right.
nonisolated enum ProfileRoute: Hashable, Sendable {
    case profile
    case adornments
    case achievements
    case settings
}

/// What the Profile flow needs from app navigation.
protocol ProfileNavigating: AnyObject {
    func pushProfile(_ route: ProfileRoute)
    func popProfile()
    /// Closes the Profile and opens a pillar.
    func openPillar(_ pillar: Pillar)
    /// Opens a Theory lesson from anywhere (bookmarks).
    func openTheoryLesson(id: String)
    /// Opens the library of recorded practice.
    func openRecordings(adavu: Int?, playing: UUID?)
    /// Pops back to Home (after a progress reset).
    func closeProfile()
}
