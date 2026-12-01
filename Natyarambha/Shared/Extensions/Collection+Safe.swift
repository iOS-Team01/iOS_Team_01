//
//  Collection+Safe.swift
//  Natyarambha
//

import Foundation

extension Collection {
    /// The element at `index`, or nil when it is out of range.
    nonisolated subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
