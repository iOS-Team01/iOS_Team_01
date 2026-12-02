import Foundation

/// Classification category for Bharatanatyam hastas (mudras).
nonisolated public enum MudraCategory: String, Codable, Sendable, CaseIterable {
    case asamyukta = "asamyukta"
    case samyukta = "samyukta"

    public var displayTitle: String {
        switch self {
        case .asamyukta: return "Asamyukta (Single Hand)"
        case .samyukta: return "Samyukta (Double Hand)"
        }
    }

    public var sanskritHeader: String {
        switch self {
        case .asamyukta: return "असंयुत हस्ताः"
        case .samyukta: return "संयुत हस्ताः"
        }
    }
}

/// Descriptive metadata for a single mudra entry in `mudra_taxonomy.json`.
nonisolated public struct MudraInfo: Codable, Sendable, Equatable {
    public let sanskrit: String
    public let description: String
    public let confusedWith: [String]

    enum CodingKeys: String, CodingKey {
        case sanskrit
        case description
        case confusedWith = "confused_with"
    }
}

/// Component rules for a Samyukta (double-hand) mudra.
nonisolated public struct SamyuktaComponentRule: Codable, Sendable, Equatable {
    public let primaryLeft: String
    public let primaryRight: String
    public let leftAllowed: [String]
    public let rightAllowed: [String]
    public let couplingType: String
    public let symmetric: Bool
    public let description: String

    enum CodingKeys: String, CodingKey {
        case primaryLeft = "primary_left"
        case primaryRight = "primary_right"
        case leftAllowed = "left_allowed"
        case rightAllowed = "right_allowed"
        case couplingType = "coupling_type"
        case symmetric
        case description
    }
}

/// Curriculum practice group defined in `mudra_taxonomy.json`.
nonisolated public struct PracticeGroup: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let title: String
    public let category: MudraCategory
    public let mudras: [String]
    public let accuracy: String

    private enum CodingKeys: String, CodingKey {
        case title, category, mudras, accuracy
    }

    public init(id: String, title: String, category: MudraCategory, mudras: [String], accuracy: String) {
        self.id = id
        self.title = title
        self.category = category
        self.mudras = mudras
        self.accuracy = accuracy
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = decoder.codingPath.last?.stringValue ?? UUID().uuidString
        self.title = try container.decode(String.self, forKey: .title)
        self.category = try container.decode(MudraCategory.self, forKey: .category)
        self.mudras = try container.decode([String].self, forKey: .mudras)
        self.accuracy = try container.decode(String.self, forKey: .accuracy)
    }
}

/// Unified mudra item used across UI and verification engine.
nonisolated public struct MudraEntry: Identifiable, Hashable, Sendable {
    public let id: String
    public let displayName: String
    public let sanskritName: String
    public let description: String
    public let category: MudraCategory
    public let confusedWith: [String]

    public var formattedTitle: String {
        sanskritName.isEmpty ? displayName : "\(sanskritName) - \(displayName)"
    }
}

/// Root JSON schema for `mudra_taxonomy.json`.
nonisolated private struct RawMudraTaxonomy: Codable {
    let allMudras: [String]
    let asamyuktaMudras: [String]
    let samyuktaMudras: [String]
    let mudraInfo: [String: MudraInfo]
    let samyuktaComponents: [String: SamyuktaComponentRule]
    let practiceGroups: [String: PracticeGroupPayload]

    enum CodingKeys: String, CodingKey {
        case allMudras = "all_mudras"
        case asamyuktaMudras = "asamyukta_mudras"
        case samyuktaMudras = "samyukta_mudras"
        case mudraInfo = "mudra_info"
        case samyuktaComponents = "samyukta_components"
        case practiceGroups = "practice_groups"
    }
}

nonisolated private struct PracticeGroupPayload: Codable {
    let title: String
    let category: MudraCategory
    let mudras: [String]
    let accuracy: String
}

/// Loads and indexes the full Bharatanatyam mudra taxonomy from `mudra_taxonomy.json`.
nonisolated public final class MudraTaxonomy: Sendable {
    public static let shared = MudraTaxonomy()

    /// Supported Asamyukta classes matching `AsamyuktaClassifier.mlmodel` (26 classes).
    public static let supportedAsamyuktaModelClasses: Set<String> = [
        "alapadma", "arala", "ardhachandra", "ardhapataka", "bhramara",
        "chandrakala", "chatura", "hamsapaksha", "hamsasya", "kangulam",
        "kapitha", "kartarimukha", "katakamukha", "mayura", "mrigashirsha",
        "mukula", "mushti", "padmakosha", "pataka", "sarpashirsha",
        "shikhara", "shukatunda", "simhamukha", "suchi", "tamrachuda", "trishula"
    ]

    /// Supported Samyukta classes matching `SamyuktaDualClassifier.mlmodel` (21 classes).
    public static let supportedSamyuktaModelClasses: Set<String> = [
        "anjali", "berunda", "chakra", "garuda", "kapotham", "karkatta",
        "kartariswastika", "katakavardhana", "khatva", "kilaka", "kurma",
        "matsya", "nagabandha", "pasha", "pushpaputa", "sakata", "samputa",
        "shanka", "shivalinga", "swastikam", "varaha"
    ]

    public let asamyuktaIDs: [String]
    public let samyuktaIDs: [String]
    public let mudraInfo: [String: MudraInfo]
    public let samyuktaComponents: [String: SamyuktaComponentRule]
    public let practiceGroups: [PracticeGroup]

    public init(bundle: Bundle = .main) {
        let url = bundle.url(forResource: "mudra_taxonomy", withExtension: "json")
            ?? Bundle(for: MudraTaxonomy.self).url(forResource: "mudra_taxonomy", withExtension: "json")

        if let url,
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(RawMudraTaxonomy.self, from: data) {
            self.asamyuktaIDs = decoded.asamyuktaMudras.filter {
                Self.supportedAsamyuktaModelClasses.contains(Self.modelLabel(for: $0))
            }
            self.samyuktaIDs = decoded.samyuktaMudras.filter {
                Self.supportedSamyuktaModelClasses.contains(Self.modelLabel(for: $0))
            }
            self.mudraInfo = decoded.mudraInfo
            self.samyuktaComponents = decoded.samyuktaComponents
            self.practiceGroups = decoded.practiceGroups
                .map { PracticeGroup(id: $0.key, title: $0.value.title, category: $0.value.category, mudras: $0.value.mudras, accuracy: $0.value.accuracy) }
                .sorted { $0.id < $1.id }
        } else {
            self.asamyuktaIDs = Self.supportedAsamyuktaModelClasses.sorted()
            self.samyuktaIDs = Self.supportedSamyuktaModelClasses.sorted()
            self.mudraInfo = [:]
            self.samyuktaComponents = [:]
            self.practiceGroups = []
        }
    }

    /// Maps taxonomy identifiers to exact Core ML model class names (e.g., `kangula` -> `kangulam`).
    public nonisolated static func modelLabel(for taxonomyID: String) -> String {
        let clean = taxonomyID.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        switch clean {
        case "kangula": return "kangulam"
        default: return clean
        }
    }

    /// Maps Core ML model class labels back to canonical `mudra_taxonomy.json` IDs.
    public nonisolated static func taxonomyID(for modelLabel: String) -> String {
        let clean = modelLabel.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        switch clean {
        case "kangulam": return "kangula"
        default: return clean
        }
    }

    public func entry(for id: String) -> MudraEntry {
        let canonical = Self.taxonomyID(for: id)
        let info = mudraInfo[canonical]
        let category: MudraCategory = samyuktaIDs.contains(canonical) ? .samyukta : .asamyukta
        return MudraEntry(
            id: canonical,
            displayName: Self.displayName(for: canonical),
            sanskritName: info?.sanskrit ?? "",
            description: info?.description ?? "",
            category: category,
            confusedWith: info?.confusedWith ?? []
        )
    }

    public func entries(for category: MudraCategory) -> [MudraEntry] {
        let ids = (category == .asamyukta) ? asamyuktaIDs : samyuktaIDs
        return ids.map { entry(for: $0) }
    }

    public var allPracticeEntries: [MudraEntry] {
        entries(for: .asamyukta) + entries(for: .samyukta)
    }

    public func isSamyukta(_ id: String) -> Bool {
        let canonical = Self.taxonomyID(for: id)
        return samyuktaIDs.contains(canonical) || Self.supportedSamyuktaModelClasses.contains(canonical)
    }

    public func componentRule(for samyuktaID: String) -> SamyuktaComponentRule? {
        samyuktaComponents[Self.taxonomyID(for: samyuktaID)]
    }

    public nonisolated static func displayName(for id: String) -> String {
        let clean = taxonomyID(for: id)
        return clean.split(separator: "_").map { $0.capitalized }.joined(separator: " ")
    }
}
