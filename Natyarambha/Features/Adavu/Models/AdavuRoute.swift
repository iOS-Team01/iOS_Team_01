//
//  AdavuRoute.swift
//  Natyarambha
//

import Foundation

/// Screens of the Adavu flow (pushed from the right).
nonisolated enum AdavuRoute: Hashable, Sendable {
    /// Ring of 12 adavus.
    case ring
    /// Variation carousel of the chosen adavu.
    case variations
    /// Step-by-step detail of one variation.
    case detail
    /// Saved attempts of the chosen adavu.
    case attempts
}

/// What the Adavu flow needs from app navigation.
protocol AdavuNavigating: AnyObject {
    var mode: LearningMode { get }
    func toggleMode()
    func push(_ route: AdavuRoute)
    func popAdavu()
    func isShowing(_ route: AdavuRoute) -> Bool
    func presentAdavuCamera()
    func dismissCover()
    /// Opens the recordings player on one take, filtered to its adavu.
    func openRecordings(adavu: Int?, playing: UUID?)
}

/// Demo speed of the step clips: Normal, Slow (½) and Slower (⅓).
nonisolated enum AdavuSpeed: Int, CaseIterable, Sendable {
    case normal = 1, slow, slower

    var title: String {
        switch self {
        case .normal: "Normal"
        case .slow: "Slow"
        case .slower: "Slower"
        }
    }
}

/// The steps shown in the detail carousel.
nonisolated enum AdavuStep {
    static let titles = ["Posture", "Footwork", "Arm movement", "Full movement"]
    static let subtitles = ["Stand tall, find the half-sit", "Place the feet on the beat", "Add the arms with the feet", "Put it all together"]

    /// The prototype shows 3 steps for even adavus and 4 for odd ones.
    static func count(forAdavu index: Int) -> Int { 3 + index % 2 }
}

/// Spelled-out counts used in "Eight ways to dance it."
nonisolated enum NumberWords {
    static let words = ["", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight"]

    static func word(_ n: Int) -> String { words.indices.contains(n) ? words[n] : "\(n)" }
}
