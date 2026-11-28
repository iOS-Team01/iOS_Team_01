//
//  LearningMode.swift
//  Natyarambha
//

import Foundation

/// The app-wide Learn / Practice mode. It is not a tab: it changes the theme
/// and what tapping an item does (open it, or go straight to the camera).
nonisolated enum LearningMode: String, Hashable, Sendable {
    case learn
    case practice

    var toggled: LearningMode { self == .learn ? .practice : .learn }
}

/// Generic loading state used by screens that read from a repository.
nonisolated enum LoadState<Value> {
    case idle
    case loading
    case loaded(Value)
    case failed(String)
}
