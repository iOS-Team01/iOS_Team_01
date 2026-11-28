//
//  Theory.swift
//  Natyarambha
//
//  The Theory syllabus (Gandharva Mahavidyalaya Mandal): parts, sections and
//  modules, plus lesson text, key terms and test questions. `TheoryDocument`
//  is the JSON shape; `TheoryCatalog` is the linked, id-addressed form the
//  features use.
//

import Foundation

// MARK: - JSON document

nonisolated struct TheoryDocument: Decodable, Sendable {
    struct Part: Decodable, Sendable {
        let number: Int
        let name: String
        let subtitle: String
        let sections: [Section]
    }

    struct Section: Decodable, Sendable {
        let id: String
        let name: String
        let icon: String
        let summary: String
        let modules: [Module]
    }

    struct Module: Decodable, Sendable {
        let name: String
        let minutes: Int
        let headline: String
        let text: String
        let chips: [String]
    }

    struct Group: Decodable, Sendable {
        let name: String
        let section: String
    }

    let parts: [Part]
    let terms: [String: [TheoryTerm]]
    let lessons: [String: [TheoryLessonBlock]]
    let groups: [Group]
    let questions: [TheoryQuestion]
    let sectionTests: [String: [Int]]
}

nonisolated struct TheoryTerm: Decodable, Hashable, Sendable {
    let term: String
    let meaning: String
}

/// One heading and paragraph of a long-form lesson.
nonisolated struct TheoryLessonBlock: Decodable, Hashable, Sendable {
    let heading: String
    let body: String
}

nonisolated struct TheoryQuestion: Decodable, Hashable, Sendable {
    /// Index into `TheoryCatalog.groups`.
    let group: Int
    let category: String
    let question: String
    let options: [String]
    let answer: Int
    let explanation: String
}

// MARK: - Linked catalog

nonisolated struct TheoryModule: Identifiable, Hashable, Sendable {
    /// Stable id, "m1" ... "m134".
    let id: String
    let name: String
    let minutes: Int
    let headline: String
    let text: String
    let chips: [String]
    let sectionID: String
    /// Position inside its section.
    let index: Int
}

nonisolated struct TheorySection: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let icon: String
    let summary: String
    let partNumber: Int
    let partName: String
    let modules: [TheoryModule]

    var minutes: Int { modules.reduce(0) { $0 + $1.minutes } }
}

nonisolated struct TheoryPart: Identifiable, Hashable, Sendable {
    let number: Int
    let name: String
    let subtitle: String
    let sections: [TheorySection]

    var id: Int { number }
    var modules: [TheoryModule] { sections.flatMap(\.modules) }
    var minutes: Int { sections.reduce(0) { $0 + $1.minutes } }
}

nonisolated struct TheoryGroup: Hashable, Sendable {
    let name: String
    let sectionID: String
}

nonisolated struct TheoryCatalog: Sendable {
    static let passMark = 70

    let parts: [TheoryPart]
    let modules: [TheoryModule]
    let groups: [TheoryGroup]
    let questions: [TheoryQuestion]
    private let sectionsByID: [String: TheorySection]
    private let modulesByID: [String: TheoryModule]
    private let terms: [String: [TheoryTerm]]
    private let lessons: [String: [TheoryLessonBlock]]
    private let sectionTests: [String: [Int]]

    static let empty = TheoryCatalog(document: TheoryDocument(
        parts: [], terms: [:], lessons: [:], groups: [], questions: [], sectionTests: [:]
    ))

    init(document: TheoryDocument) {
        var counter = 0
        var sectionMap: [String: TheorySection] = [:]
        var moduleList: [TheoryModule] = []
        var partList: [TheoryPart] = []
        for part in document.parts {
            var sections: [TheorySection] = []
            for section in part.sections {
                var modules: [TheoryModule] = []
                for (index, m) in section.modules.enumerated() {
                    counter += 1
                    modules.append(TheoryModule(
                        id: "m\(counter)", name: m.name, minutes: m.minutes, headline: m.headline,
                        text: m.text, chips: m.chips, sectionID: section.id, index: index
                    ))
                }
                let linked = TheorySection(
                    id: section.id, name: section.name, icon: section.icon, summary: section.summary,
                    partNumber: part.number, partName: part.name, modules: modules
                )
                sectionMap[section.id] = linked
                sections.append(linked)
                moduleList += modules
            }
            partList.append(TheoryPart(number: part.number, name: part.name, subtitle: part.subtitle, sections: sections))
        }
        parts = partList
        modules = moduleList
        sectionsByID = sectionMap
        modulesByID = Dictionary(uniqueKeysWithValues: moduleList.map { ($0.id, $0) })
        groups = document.groups.map { TheoryGroup(name: $0.name, sectionID: $0.section) }
        questions = document.questions
        terms = document.terms
        lessons = document.lessons
        sectionTests = document.sectionTests
    }

    // MARK: Lookup

    func section(_ id: String) -> TheorySection? { sectionsByID[id] }
    func module(_ id: String) -> TheoryModule? { modulesByID[id] }
    func part(_ number: Int) -> TheoryPart? { parts.first { $0.number == number } }

    func section(of module: TheoryModule) -> TheorySection? { sectionsByID[module.sectionID] }

    func next(after module: TheoryModule) -> TheoryModule? {
        guard let section = section(of: module), section.modules.indices.contains(module.index + 1) else { return nil }
        return section.modules[module.index + 1]
    }

    func previous(before module: TheoryModule) -> TheoryModule? {
        guard module.index > 0, let section = section(of: module) else { return nil }
        return section.modules[module.index - 1]
    }

    func terms(for module: TheoryModule) -> [TheoryTerm]? { terms[module.name] }

    /// Long-form lesson, or the module's own text as a single block.
    func lesson(for module: TheoryModule) -> [TheoryLessonBlock] {
        lessons[module.name] ?? [TheoryLessonBlock(heading: "", body: module.text)]
    }

    /// Question indices for a section's test.
    func testQuestions(section id: String) -> [Int] { sectionTests[id] ?? [] }

    /// Unique question indices across a part's sections.
    func testQuestions(part: TheoryPart) -> [Int] {
        var seen = Set<Int>()
        return part.sections.flatMap { testQuestions(section: $0.id) }.filter { seen.insert($0).inserted }
    }

    /// Reading time at 150 words a minute.
    func readingMinutes(_ module: TheoryModule) -> Int {
        let blocks = lesson(for: module).map { "\($0.heading) \($0.body)" }.joined(separator: " ")
        let termText = (terms(for: module) ?? []).map { "\($0.term) \($0.meaning)" }.joined(separator: " ")
        let words = "\(module.headline) \(module.text) \(blocks) \(termText)"
            .split(whereSeparator: \.isWhitespace).count
        return max(1, Int((Double(words) / 150).rounded(.up)))
    }
}
