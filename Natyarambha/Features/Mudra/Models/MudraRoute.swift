//
//  MudraRoute.swift
//  Natyarambha
//

import Foundation

/// Screens of the Mudra flow (pushed from the right).
nonisolated enum MudraRoute: Hashable, Sendable {
    /// Landing screen with Asamyukta and Samyukta semicircles.
    case landing
    /// 3D rotating globe of mudra bells.
    case globe
    /// 3D hand model and detail for the chosen mudra.
    case detail
    /// Step-by-step reading of a specific viniyoga.
    case viniyoga(Int)
}

/// What the Mudra flow needs from app navigation.
protocol MudraNavigating: AnyObject {
    var mode: LearningMode { get }
    func toggleMode()
    func pushMudra(_ route: MudraRoute)
    func popMudra()
    func popToMudraGlobe()
    func presentMudraCamera()
    func dismissCover()
}
