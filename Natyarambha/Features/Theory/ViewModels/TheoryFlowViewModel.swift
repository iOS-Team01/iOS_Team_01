//
//  TheoryFlowViewModel.swift
//  Natyarambha
//
//  State and rules of the Theory hub, part and section screens: levels,
//  sequential unlocking, search, and opening the lesson/test cover.
//

import SwiftUI
import Observation

protocol TheoryStudyHost: AnyObject {
    func studyClose()
    func studyPauseExam(_ study: TheoryStudyViewModel)
    func studyRevise(sectionID: String)
    func studyExamStarted(_ study: TheoryStudyViewModel)
    func studyExamEnded()
    func studyToast(_ message: String)
    /// Levels Test Mode can draw from, for the brief's level menu.
    func studyExamLevels() -> [TheoryExamLevel]
    /// Switches Test Mode to another level and rebuilds the brief.
    func studySelectExamLevel(_ level: TheoryExamLevel)
}

/// One entry in Test Mode's level menu.
struct TheoryExamLevel: Identifiable, Equatable {
    /// 0 for All Levels, otherwise the part number.
    let id: Int
    /// "All Levels" or "Level 2 · Madhyama Pratham".
    let title: String
    let questionCount: Int
}

@Observable
final class TheoryFlowViewModel: TheoryStudyHost {
    enum Level: Hashable {
        case all
        case part(Int)
    }

    let catalog: TheoryCatalog
    let speech = SpeechReader()

    // Hub
    /// The level Test Mode draws from; chosen on the Test Mode brief.
    private(set) var level: Level = .all
    private(set) var selectedPartIndex: Int?
    var searchText = ""
    var isSearchActive = false
    private(set) var recentSearches: [String] = []

    // Part and section screens
    private(set) var currentPartNumber: Int?
    private(set) var currentSectionID = ""

    // Study cover
    private(set) var study: TheoryStudyViewModel?
    /// A started test that can be resumed after leaving the cover.
    private(set) var exam: TheoryStudyViewModel?

    private weak var navigator: TheoryNavigating?
    private let progress: ProgressStore
    private let toasts: ToastCenter
    private let sheets: SheetCenter
    private let haptics: HapticPlaying
    private let sound: SoundPlaying

    init(catalog: TheoryCatalog, navigator: TheoryNavigating, progress: ProgressStore,
         toasts: ToastCenter, sheets: SheetCenter, haptics: HapticPlaying, sound: SoundPlaying) {
        self.catalog = catalog
        self.navigator = navigator
        self.progress = progress
        self.toasts = toasts
        self.sheets = sheets
        self.haptics = haptics
        self.sound = sound
    }

    // MARK: Rules

    func isDone(_ module: TheoryModule) -> Bool { progress.isDone(module) }

    func isUnlocked(_ module: TheoryModule) -> Bool {
        module.index == 0 || catalog.previous(before: module).map(isDone) ?? true
    }

    func isBookmarked(_ module: TheoryModule) -> Bool { progress.bookmarkedModules.contains(module.id) }

    /// First module that is unlocked and not yet done.
    func currentModule(in section: TheorySection) -> TheoryModule? {
        section.modules.first { !isDone($0) && isUnlocked($0) }
    }

    func doneCount(_ section: TheorySection) -> Int { section.modules.filter(isDone).count }
    func isComplete(_ section: TheorySection) -> Bool { doneCount(section) == section.modules.count }
    func doneCount(_ part: TheoryPart) -> Int { part.modules.filter(isDone).count }
    func isComplete(_ part: TheoryPart) -> Bool { doneCount(part) == part.modules.count }

    var partsFinished: Int { catalog.parts.filter(isComplete).count }

    var bookmarkedModules: [TheoryModule] {
        catalog.modules.filter { progress.bookmarkedModules.contains($0.id) }
    }

    // MARK: Level

    var levelName: String {
        switch level {
        case .all: "All Levels"
        case .part(let n): catalog.part(n)?.name ?? "All Levels"
        }
    }

    /// The journey carousel always shows every level.
    var visibleParts: [TheoryPart] { catalog.parts }

    /// Question indices the exam draws from at the chosen level.
    var examQuestionIDs: [Int] {
        switch level {
        case .all:
            return catalog.parts.flatMap { part in
                part.sections.compactMap { catalog.testQuestions(section: $0.id).first }
            }
        case .part(let n):
            return catalog.part(n).map { catalog.testQuestions(part: $0) } ?? []
        }
    }

    /// 0 for All Levels, otherwise the part number.
    var levelID: Int {
        if case .part(let n) = level { return n }
        return 0
    }

    var examMinutes: Int { max(10, Int(ceil(Double(examQuestionIDs.count) * 0.75))) }

    var isExamLive: Bool {
        guard let exam, exam.screen != .result else { return false }
        return exam.examSecondsLeft > 0
    }

    /// Sets Test Mode's level and brings that part to the front of the carousel.
    func setLevel(_ newLevel: Level) {
        level = newLevel
        if case .part(let n) = newLevel { selectedPartIndex = n - 1 }
    }

    /// The carousel's selected card, defaulting to the first unfinished part.
    var selectedIndex: Int {
        if let selectedPartIndex { return selectedPartIndex }
        return catalog.parts.firstIndex { !isComplete($0) } ?? 0
    }

    func selectPart(index: Int) {
        guard catalog.parts.indices.contains(index) else { return }
        selectedPartIndex = index
    }

    // MARK: Navigation

    func back() {
        navigator?.popTheory()
    }

    func openPart(_ part: TheoryPart) {
        currentPartNumber = part.number
        navigator?.pushTheory(.part(part.number))
    }

    /// Tapping the selected card opens it; tapping another selects it first.
    func tapPartCard(_ part: TheoryPart) {
        let index = part.number - 1
        if index != selectedIndex { selectPart(index: index) } else { openPart(part) }
    }

    func openSection(_ id: String) {
        currentSectionID = id
        navigator?.pushTheory(.section(id))
    }

    var currentSection: TheorySection? { catalog.section(currentSectionID) }

    // MARK: Search

    var isSearching: Bool { isSearchActive || !searchText.trimmingCharacters(in: .whitespaces).isEmpty }

    var searchResults: TheorySearchResults {
        let q = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return TheorySearchResults() }
        let sections = catalog.parts.flatMap(\.sections).filter {
            "\($0.name) \($0.partName) \($0.summary)".lowercased().contains(q)
        }
        let modules = catalog.modules.filter {
            "\($0.name) \($0.chips.joined(separator: " ")) \($0.headline)".lowercased().contains(q)
        }
        return TheorySearchResults(sections: sections, modules: Array(modules.prefix(16)))
    }

    func rememberSearch() {
        let q = searchText.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return }
        recentSearches = Array(([q] + recentSearches.filter { $0 != q }).prefix(3))
    }

    func cancelSearch() {
        searchText = ""
        isSearchActive = false
    }

    // MARK: Study cover

    func openLesson(_ module: TheoryModule) {
        guard isUnlocked(module) else {
            let previous = catalog.previous(before: module)?.name ?? "the previous module"
            toasts.show("Complete \(previous) first")
            return
        }
        study = makeStudy()
        study?.showLesson(module)
        navigator?.presentTheoryStudy()
    }

    func openLesson(id: String) {
        guard let module = catalog.module(id) else { return }
        openLesson(module)
    }

    func startSectionTest(_ section: TheorySection) {
        guard isComplete(section) else {
            toasts.show("Finish all modules to unlock this test")
            return
        }
        study = makeStudy()
        study?.configureQuiz(
            title: "\(section.name) Test",
            eyebrow: "Section test · \(section.partName)",
            ids: catalog.testQuestions(section: section.id),
            context: .section(section)
        )
        navigator?.presentTheoryStudy()
    }

    func startPartTest(_ part: TheoryPart) {
        guard isComplete(part) else {
            toasts.show("Finish all \(part.modules.count) modules to unlock this test")
            return
        }
        study = makeStudy()
        study?.configureQuiz(
            title: "\(part.name) Test",
            eyebrow: part.name,
            ids: catalog.testQuestions(part: part),
            context: .part(part)
        )
        navigator?.presentTheoryStudy()
    }

    /// Opens Test Mode, or resumes a running one.
    func openExam() {
        if let exam, exam.screen != .result {
            study = exam
            if exam.examSecondsLeft <= 0 {
                navigator?.presentTheoryStudy()
                toasts.show("Time's up. Your test was submitted.")
                exam.finish()
                return
            }
            exam.resumeClock()
            navigator?.presentTheoryStudy()
            return
        }
        study = makeStudy()
        study?.configureExam(levelName: levelName, levelID: levelID, ids: examQuestionIDs, minutes: examMinutes)
        navigator?.presentTheoryStudy()
    }

    private func makeStudy() -> TheoryStudyViewModel {
        TheoryStudyViewModel(
            catalog: catalog, progress: progress, speech: speech,
            haptics: haptics, sound: sound, host: self
        )
    }

    // MARK: TheoryStudyHost

    func studyClose() {
        speech.stop()
        if let study, study === exam, study.screen == .result { exam = nil }
        study?.stopClocks()
        navigator?.dismissTheoryStudy()
        // Let the cover slide away before dropping its content.
        let closing = study
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(550))
            if self?.study === closing { self?.study = nil }
        }
    }

    func studyPauseExam(_ paused: TheoryStudyViewModel) {
        paused.stopClocks()
        navigator?.dismissTheoryStudy()
        toasts.show("Test paused. The timer is still running.", actionTitle: "Resume") { [weak self] in
            self?.openExam()
        }
    }

    func studyRevise(sectionID: String) {
        studyClose()
        openSection(sectionID)
    }

    func studyExamStarted(_ started: TheoryStudyViewModel) { exam = started }
    func studyExamEnded() { exam = nil }
    func studyToast(_ message: String) { toasts.show(message) }

    func studyExamLevels() -> [TheoryExamLevel] {
        let all = TheoryExamLevel(
            id: 0,
            title: "All Levels",
            questionCount: catalog.parts.reduce(0) { $0 + $1.sections.count }
        )
        return [all] + catalog.parts.map { part in
            TheoryExamLevel(
                id: part.number,
                title: "Level \(part.number) · \(part.name)",
                questionCount: catalog.testQuestions(part: part).count
            )
        }
    }

    func studySelectExamLevel(_ choice: TheoryExamLevel) {
        level = choice.id == 0 ? .all : .part(choice.id)
        study?.configureExam(levelName: levelName, levelID: levelID, ids: examQuestionIDs, minutes: examMinutes)
    }
}
