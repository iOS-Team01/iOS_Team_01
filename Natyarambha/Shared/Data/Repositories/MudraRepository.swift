//
//  MudraRepository.swift
//  Natyarambha
//

import Foundation

/// The only swap point for mudra content (bundle now, API later).
nonisolated protocol MudraRepository: Sendable {
    func families() async throws -> [MudraFamily]
}

nonisolated struct DefaultMudraRepository: MudraRepository {
    let store: ContentStore

    init(store: ContentStore = ContentStore()) {
        self.store = store
    }

    func families() async throws -> [MudraFamily] {
        try await store.load([MudraFamily].self, resource: "mudras")
    }

    func familiesSync() -> [MudraFamily] {
        store.loadSync([MudraFamily].self, resource: "mudras") ?? []
    }
}
