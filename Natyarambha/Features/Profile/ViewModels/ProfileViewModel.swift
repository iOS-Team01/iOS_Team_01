//
//  ProfileViewModel.swift
//  Natyarambha
//
//  Presents progress as a dancer who dresses as you learn: adornments, titles,
//  streaks, the week view and achievements. All rules live in Shared/Domain;
//  this adapts them to the Profile screens.
//

import SwiftUI
import Observation

@Observable
final class ProfileViewModel {
    let preferences: AppPreferences

    /// Demo slider on the Adornments page; nil means "use my progress".
    var previewFraction: Double?
    /// Ornament highlighted after being tapped or announced.
    private(set) var selectedOrnament: String?
    /// The reset row asks for a second tap.
    private(set) var isResetArmed = false
    /// The Theory level the learner is following (shown under the title).
    var theoryLevel: () -> Int = { 1 }

    private let progress: ProgressStore
    private let catalog: TheoryCatalog
    private let adavuNames: [String]
    private weak var navigator: ProfileNavigating?
    private let toasts: ToastCenter
    private let sheets: SheetCenter
    private var highlightTask: Task<Void, Never>?
    private var armTask: Task<Void, Never>?

    init(progress: ProgressStore, preferences: AppPreferences, catalog: TheoryCatalog, adavuNames: [String],
         navigator: ProfileNavigating, toasts: ToastCenter, sheets: SheetCenter) {
        self.progress = progress
        self.preferences = preferences
        self.catalog = catalog
        self.adavuNames = adavuNames
        self.navigator = navigator
        self.toasts = toasts
        self.sheets = sheets
    }

    // MARK: Navigation

    func back() { navigator?.popProfile() }
    func openAdornments() { selectedOrnament = nil; navigator?.pushProfile(.adornments) }
    func openAchievements() { navigator?.pushProfile(.achievements) }
    func openSettings() { navigator?.pushProfile(.settings) }
    func openPillar(_ pillar: Pillar) { navigator?.openPillar(pillar) }

    /// Leaving the Adornments page drops the demo preview.
    func closeAdornments() {
        previewFraction = nil
        selectedOrnament = nil
        navigator?.popProfile()
    }

    /// Opens the Adornments page with one ornament picked out.
    func showAdornment(_ id: String) {
        navigator?.pushProfile(.adornments)
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            self?.pickOrnament(id)
        }
    }

    // MARK: Progress

    var pillars: [Pillar: PillarProgress] { progress.pillarProgress }

    var status: AdornmentStatus {
        AdornmentRules.evaluate(pillars, previewFraction: previewFraction)
    }

    /// What the dancer wears right now (preview-aware).
    var worn: Set<String> { status.earned }
    var wornCount: Int { worn.count }
    var isEveryAdornmentOn: Bool { wornCount == AdornmentRules.all.count }
    var isPreviewing: Bool { previewFraction != nil }

    /// Share of the Home profile ring, from real progress only.
    var ringFraction: Double {
        Double(AdornmentRules.evaluate(pillars).earned.count) / Double(AdornmentRules.all.count)
    }

    var title: DancerTitle { DancerTitle.title(forAdornments: wornCount) }
    var nextLine: String { AdornmentRules.nextLine(status, pillars, preview: isPreviewing) }

    func needText(_ pillar: Pillar) -> String? {
        guard let next = status.next[pillar] else { return nil }
        return AdornmentRules.needText(pillar, next, pillars, preview: isPreviewing)
    }

    func wornCount(in pillar: Pillar) -> Int {
        AdornmentRules.adornments(of: pillar).filter { worn.contains($0.id) }.count
    }

    var bellCount: Int { progress.bellCount }
    var streak: Int { progress.streak }
    var longestStreak: Int { progress.longestStreak }
    var bestDayMinutes: Int { progress.bestDayMinutes }
    var lessonsDone: Int { progress.completedModules.count }

    // MARK: Week

    var weekDays: [ProgressStore.WeekDay] { progress.weekDays }
    func minutes(on day: ProgressStore.WeekDay) -> Int { progress.practiceMinutes[day.key] ?? 0 }
    func didPractise(_ day: ProgressStore.WeekDay) -> Bool { minutes(on: day) > 0 }
    var weekMinutes: Int { weekDays.reduce(0) { $0 + minutes(on: $1) } }
    var weekDaysPractised: Int { weekDays.filter(didPractise).count }
    var practisedToday: Bool { progress.practiceMinutes[ProgressStore.dayKey(.now)] != nil }

    // MARK: Achievements

    var partsFinished: Int {
        catalog.parts.filter { part in part.modules.allSatisfy(progress.isDone) }.count
    }

    var achievements: [Achievement] {
        AchievementRules.all(progress.achievementInputs(partsFinished: partsFinished))
    }

    /// Badges for the Profile: earned first, then closest to done.
    var topAchievements: [Achievement] {
        achievements.sorted { a, b in
            if a.isEarned != b.isEarned { return a.isEarned }
            return Double(a.value) / Double(a.target) > Double(b.value) / Double(b.target)
        }
        .prefix(6)
        .map { $0 }
    }

    // MARK: Practice

    var recordingCount: Int { progress.totalRecordings }
    var bookmarkCount: Int { progress.bookmarkedModules.count }

    func showAchievement(_ achievement: Achievement) {
        sheets.present(achievement.name) { AchievementSheet(achievement: achievement) }
    }

    func showRecordings() {
        let rows: [RecordingRow] = progress.attempts
            .flatMap { adavu, list in
                list.enumerated().map { RecordingRow(adavu: adavuNames.indices.contains(adavu) ? adavuNames[adavu] : "Adavu \(adavu + 1)",
                                                      attempt: $0.offset + 1, detail: "\($0.element.durationText) · \($0.element.timeText)",
                                                      date: $0.element.recordedAt) }
            }
            .sorted { $0.date > $1.date }
        sheets.present("Recordings") { RecordingsSheet(rows: rows) }
    }

    func showBookmarks() {
        let modules = catalog.modules.filter { progress.bookmarkedModules.contains($0.id) }
        let rows = modules.map { BookmarkRow(id: $0.id, name: $0.name, detail: "\(catalog.section(of: $0)?.name ?? "") · \($0.minutes) min") }
        sheets.present("Bookmarked lessons") {
            BookmarksSheet(rows: rows) { [weak self] id in
                self?.sheets.dismiss()
                self?.navigator?.openTheoryLesson(id: id)
            }
        }
    }

    // MARK: Adornments page

    func pickOrnament(_ id: String) {
        selectedOrnament = id
        highlightTask?.cancel()
        highlightTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(2600))
            guard !Task.isCancelled else { return }
            self?.selectedOrnament = nil
        }
    }

    func useMyProgress() { previewFraction = nil }

    // MARK: Settings

    func changeGoal(by delta: Int) {
        preferences.weeklyGoal = max(1, min(7, preferences.weeklyGoal + delta))
    }

    /// First tap arms the reset, the second within three seconds performs it.
    func resetTapped() {
        if isResetArmed {
            armTask?.cancel()
            isResetArmed = false
            progress.resetAll()
            preferences.reset()
            toasts.show("Progress reset")
            navigator?.closeProfile()
            return
        }
        isResetArmed = true
        armTask?.cancel()
        armTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            self?.isResetArmed = false
        }
    }
}

// MARK: - Sheet rows

nonisolated struct RecordingRow: Identifiable, Sendable {
    let id = UUID()
    let adavu: String
    let attempt: Int
    let detail: String
    let date: Date
}

nonisolated struct BookmarkRow: Identifiable, Sendable {
    let id: String
    let name: String
    let detail: String
}
