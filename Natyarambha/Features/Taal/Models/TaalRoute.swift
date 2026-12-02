//
//  TaalRoute.swift
//  Natyarambha
//

import Foundation

/// Screens of the Taal flow (pushed from the right).
nonisolated enum TaalRoute: Hashable, Sendable {
    /// Hub with the hanging Jati, Sapta Tala and Nadai medallions.
    case landing
    case jati
    case saptaTala
    case nadai
}

/// What the Taal flow needs from app navigation.
protocol TaalNavigating: AnyObject {
    func pushTaal(_ route: TaalRoute)
    func popTaal()
}
