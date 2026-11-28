//
//  TheoryRoute.swift
//  Natyarambha
//

import Foundation

/// Screens of the Theory flow, pushed from the right. Lessons and tests are
/// not routes: they live in one full-screen cover whose state swaps in place.
nonisolated enum TheoryRoute: Hashable, Sendable {
    /// Hub: level menu, Test Mode and the carousel of parts.
    case hub
    /// One part (level) with its sections, by part number.
    case part(Int)
    /// A section's path of modules, by section id.
    case section(String)
}

/// What the Theory flow needs from app navigation.
protocol TheoryNavigating: AnyObject {
    func pushTheory(_ route: TheoryRoute)
    func popTheory()
    func presentTheoryStudy()
    func dismissTheoryStudy()
}
