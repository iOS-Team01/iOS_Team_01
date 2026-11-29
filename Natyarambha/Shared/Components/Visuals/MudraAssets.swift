import Foundation
import UIKit

/// Single sub-mesh part decoded from `hand3d.json`.
nonisolated struct Hand3DPart: Decodable, Sendable {
    let m: String
    let c: String
    let r: Double
    let lo: [Double]
    let s: [Double]
    let p: String
    let n: String
    let i: String
    let w: Int
}

/// Loads and caches 3D mudra hand models (`hand3d.json`) and globe bell thumbnails (`handthumb.json`).
enum MudraAssets {
    /// All 47 mudra keys bundled with 3D meshes and rendered thumbnails.
    static let knownKeys: Set<String> = [
        "pataka", "tripataka", "ardhapataka", "kartarimukha", "mayura",
        "ardhachandra", "arala", "shukatunda", "mushti", "shikhara",
        "kapitha", "katakamukha", "suchi", "chandrakala", "padmakosha",
        "sarpashirsha", "mrigashirsha", "simhamukha", "kangula", "alapadma",
        "chatura", "bhramara", "hamsasya", "hamsapaksha", "mukula",
        "tamrachuda", "trishula", "anjali", "kapota", "karkata",
        "svastika", "pushpaputa", "shivalinga", "katakavardhana", "kartari-svastika",
        "shakata", "shankha", "chakra", "pasha", "kilaka",
        "matsya", "kurma", "varaha", "garuda", "nagabandha",
        "khatva", "bherunda"
    ]

    private static var thumbnailCache: [String: UIImage]?
    private static var modelsCache: [String: [Hand3DPart]]?
    private static var modelsLoadTask: Task<[String: [Hand3DPart]], Never>?

    static func normalizedKey(for mudraName: String) -> String {
        mudraName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func has3DModel(for mudraName: String) -> Bool {
        knownKeys.contains(normalizedKey(for: mudraName))
    }

    /// Returns the pre-rendered WebP thumbnail for the given mudra, if available.
    static func thumbnail(for mudraName: String) -> UIImage? {
        let key = normalizedKey(for: mudraName)
        guard knownKeys.contains(key) else { return nil }
        if thumbnailCache == nil {
            thumbnailCache = loadThumbnails()
        }
        return thumbnailCache?[key]
    }

    /// Lazily decodes `hand3d.json` off the main actor and returns parts for the requested mudra.
    static func modelParts(for mudraName: String) async -> [Hand3DPart]? {
        let key = normalizedKey(for: mudraName)
        guard knownKeys.contains(key) else { return nil }

        if let cached = modelsCache {
            return cached[key]
        }

        let task = modelsLoadTask ?? Task<[String: [Hand3DPart]], Never> {
            await Self.decodeModelsInBackground()
        }
        modelsLoadTask = task

        let decoded = await task.value
        if modelsCache == nil {
            modelsCache = decoded
        }
        modelsLoadTask = nil
        return decoded[key]
    }

    private static func loadThumbnails() -> [String: UIImage] {
        guard let url = Bundle.main.url(forResource: "handthumb", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let rawMap = try? JSONDecoder().decode([String: String].self, from: data) else {
            return [:]
        }

        var images: [String: UIImage] = [:]
        images.reserveCapacity(rawMap.count)
        for (key, dataURI) in rawMap {
            let base64: String
            if let markerRange = dataURI.range(of: ";base64,") {
                base64 = String(dataURI[markerRange.upperBound...])
            } else {
                base64 = dataURI
            }
            guard let imgData = Data(base64Encoded: base64),
                  let image = UIImage(data: imgData) else {
                continue
            }
            images[key.lowercased()] = image
        }
        return images
    }

    private nonisolated static func decodeModelsInBackground() async -> [String: [Hand3DPart]] {
        guard let url = Bundle.main.url(forResource: "hand3d", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: [Hand3DPart]].self, from: data) else {
            return [:]
        }
        return decoded
    }
}
