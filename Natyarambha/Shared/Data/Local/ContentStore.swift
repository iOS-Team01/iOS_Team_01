//
//  ContentStore.swift
//  Natyarambha
//
//  Loads bundled seed content (Resources/SeedData). The JSON has the same
//  shape the API will return, so a remote source can replace it later.
//

import Foundation

nonisolated enum ContentStoreError: Error {
    case missingResource(String)
}

nonisolated struct ContentStore: Sendable {
    let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func load<T: Decodable>(_ type: T.Type, resource: String) async throws -> T {
        guard let url = bundle.url(forResource: resource, withExtension: "json") else {
            throw ContentStoreError.missingResource(resource)
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(T.self, from: data)
    }

    func loadSync<T: Decodable>(_ type: T.Type, resource: String) -> T? {
        guard let url = bundle.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
