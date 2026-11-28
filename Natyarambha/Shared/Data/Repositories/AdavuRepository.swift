//
//  AdavuRepository.swift
//  Natyarambha
//

import Foundation

/// The only swap point for adavu content (bundle now, API later).
nonisolated protocol AdavuRepository: Sendable {
    func adavus() async throws -> [Adavu]
}

nonisolated struct DefaultAdavuRepository: AdavuRepository {
    let store: ContentStore

    init(store: ContentStore = ContentStore()) {
        self.store = store
    }

    func adavus() async throws -> [Adavu] {
        try await store.load([Adavu].self, resource: "adavus")
    }

    func adavusSync() -> [Adavu] {
        store.loadSync([Adavu].self, resource: "adavus") ?? []
    }
}
