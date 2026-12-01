//
//  TheoryRepository.swift
//  Natyarambha
//

import Foundation

/// The only swap point for Theory content (bundle now, API later).
nonisolated protocol TheoryRepository: Sendable {
    func catalog() async throws -> TheoryCatalog
}

nonisolated struct DefaultTheoryRepository: TheoryRepository {
    let store: ContentStore

    init(store: ContentStore = ContentStore()) {
        self.store = store
    }

    func catalog() async throws -> TheoryCatalog {
        TheoryCatalog(document: try await store.load(TheoryDocument.self, resource: "theory"))
    }

    func catalogSync() -> TheoryCatalog {
        guard let document = store.loadSync(TheoryDocument.self, resource: "theory") else { return .empty }
        return TheoryCatalog(document: document)
    }
}
