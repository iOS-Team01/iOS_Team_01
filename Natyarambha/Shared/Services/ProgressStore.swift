//
//  ProgressStore.swift
//  Natyarambha
//
//  Observable projection of the learner's progress, shared by every feature:
//  Home shows the bell count, Adavu stores attempts, Mudra marks lessons,
//  Taal records rhythms played, Theory records finished modules and passed
//  tests, and the Profile derives adornments, streaks and badges from it.
//
//  Bells are earned once per achievement key, so repeating something never
//  pays twice. Progress and attempts are saved to UserDefaults; the attempt
//  videos themselves are files on the device (see RecordingStore).
//

import Foundation
import Observation

@Observable
final class ProgressStore {
    /// Bells earned (shown in the Home top bar).
    private(set) var bellCount = 0

    /// Saved attempts per adavu index. The videos live in `RecordingStore`.
    private(set) var attempts: [Int: [AdavuAttempt]] = [:]

    /// Viniyogas marked as read, per mudra.
    private(set) var readViniyogas: [MudraKey: Set<Int>] = [:]
    /// Mudra lessons completed in Learn mode.
    private(set) var completedLessons: Set<MudraKey> = []
    /// Mudras held successfully in Practice mode.
    private(set) var practicedMudras: Set<MudraKey> = []

    /// Taal ideas played at least once: "j<jati>", "t<tala>", "n<nadai>".
    private(set) var taalSeen: Set<String> = []

    /// Theory modules marked complete, by module id.
    private(set) var completedModules: Set<String> = []
    /// Bookmarked Theory modules.
    private(set) var bookmarkedModules: Set<String> = []
    /// Theory tests passed (any kind).
    private(set) var testsPassed = 0

    /// Minutes practised per day, keyed "yyyy-MM-dd".
    private(set) var practiceMinutes: [String: Int] = [:]

    /// Adornments already announced.
    private(set) var earnedAdornments: Set<String> = []

    /// Sizes the Profile measures progress against.
    private(set) var theoryModuleTotal = 134
    let adavuTotal = 12
    let mudraTotal = 52
    /// 5 jatis, 7 talas and 5 nadais.
    let taalTotal = 17

    var rewards: RewardCenter?

    private var awardedKeys: Set<String> = []
    private let defaults: UserDefaults
    private let storeKey = "natyam.progress.v1"
    private var isRestoring = true

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        restore()
        isRestoring = false
        // Adornments already worn at launch are not announced again.
        earnedAdornments = AdornmentRules.evaluate(pillarProgress).earned
    }

    func configure(theoryModuleTotal: Int) {
        guard theoryModuleTotal > 0 else { return }
        self.theoryModuleTotal = theoryModuleTotal
    }

    // MARK: Bells and adornments

    /// Pays `bells` once per `key`, then checks for new adornments.
    func award(_ key: String, bells: Int, reason: String) {
        if awardedKeys.insert(key).inserted {
            bellCount += bells
            rewards?.showBells(bells, reason: reason)
        }
        announceNewAdornments()
        persist()
    }

    private func announceNewAdornments() {
        let now = AdornmentRules.evaluate(pillarProgress).earned
        let fresh = AdornmentRules.all.filter { now.contains($0.id) && !earnedAdornments.contains($0.id) }
        guard !fresh.isEmpty else { return }
        earnedAdornments.formUnion(fresh.map(\.id))
        rewards?.showAdornments(fresh)
    }

    // MARK: Adavu

    func attempts(for adavu: Int) -> [AdavuAttempt] {
        attempts[adavu] ?? []
    }

    func addAttempt(_ attempt: AdavuAttempt, to adavu: Int, adavuName: String, variationName: String) {
        attempts[adavu, default: []].append(attempt)
        logPractice(minutes: max(1, Int((Double(attempt.duration) / 60).rounded())))
        award("a:\(adavu)", bells: 3, reason: "First recording of \(adavuName)")
        award("a:\(adavu):\(attempt.variation)", bells: 1, reason: "\(adavuName) \(variationName)")
    }

    @discardableResult
    func removeAttempt(at index: Int, from adavu: Int) -> AdavuAttempt? {
        guard var list = attempts[adavu], list.indices.contains(index) else { return nil }
        let removed = list.remove(at: index)
        attempts[adavu] = list
        persist()
        return removed
    }

    /// Takes saved for one variation of an adavu.
    func attemptCount(adavu: Int, variation: Int) -> Int {
        attempts(for: adavu).filter { $0.variation == variation }.count
    }

    func renameAttempt(id: UUID, in adavu: Int, to title: String) {
        guard let i = attempts[adavu]?.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        attempts[adavu]?[i].title = trimmed.isEmpty ? nil : String(trimmed.prefix(40))
        persist()
    }

    func insertAttempt(_ attempt: AdavuAttempt, at index: Int, to adavu: Int) {
        var list = attempts[adavu] ?? []
        let clamped = max(0, min(list.count, index))
        list.insert(attempt, at: clamped)
        attempts[adavu] = list
        persist()
    }

    // MARK: Mudra

    func readSet(for key: MudraKey) -> Set<Int> {
        readViniyogas[key] ?? []
    }

    func setRead(_ read: Bool, viniyoga: Int, of key: MudraKey) {
        if read {
            readViniyogas[key, default: []].insert(viniyoga)
        } else {
            readViniyogas[key]?.remove(viniyoga)
        }
        persist()
    }

    /// Marks a lesson complete. The first completion of each mudra earns bells.
    func completeLesson(_ key: MudraKey, name: String) {
        completedLessons.insert(key)
        logPractice(minutes: 2)
        award("m:\(key.family):\(key.index)", bells: 2, reason: "\(name) lesson")
    }

    func markPracticed(_ key: MudraKey, name: String) {
        practicedMudras.insert(key)
        logPractice(minutes: 1)
        award("p:\(key.family):\(key.index)", bells: 1, reason: "\(name) practice")
    }

    func isLearnedOrPracticed(_ key: MudraKey) -> Bool {
        completedLessons.contains(key) || practicedMudras.contains(key)
    }

    // MARK: Taal

    func markTaalSeen(_ key: String) {
        taalSeen.insert(key)
        logPractice(minutes: 1)
        award("t:\(key)", bells: 1, reason: "New rhythm played")
    }

    // MARK: Theory

    func isDone(_ module: TheoryModule) -> Bool { completedModules.contains(module.id) }

    func completeModule(_ module: TheoryModule) {
        completedModules.insert(module.id)
        logPractice(minutes: module.minutes)
        award("h:\(module.id)", bells: 1, reason: "\(module.name) complete")
    }

    /// Undo of a completion. Bells already paid stay earned.
    func uncompleteModule(_ module: TheoryModule) {
        completedModules.remove(module.id)
        persist()
    }

    @discardableResult
    func toggleBookmark(_ module: TheoryModule) -> Bool {
        let added = bookmarkedModules.insert(module.id).inserted
        if !added { bookmarkedModules.remove(module.id) }
        persist()
        return added
    }

    enum TestKind: String {
        case module, section, part, exam

        var bells: Int {
            switch self {
            case .module: 1
            case .section: 2
            case .part: 3
            case .exam: 5
            }
        }

        var label: String {
            switch self {
            case .module: "Module test"
            case .section: "Section test"
            case .part: "Level test"
            case .exam: "Test Mode"
            }
        }
    }

    func recordPassedTest(_ kind: TestKind, id: String) {
        testsPassed += 1
        award("q:\(kind.rawValue):\(id)", bells: kind.bells, reason: "\(kind.label) passed")
    }

    // MARK: Practice log

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func dayKey(_ date: Date) -> String { dayFormatter.string(from: date) }

    func logPractice(minutes: Int) {
        let key = Self.dayKey(.now)
        practiceMinutes[key, default: 0] += max(1, minutes)
        persist()
    }

    /// Consecutive practised days ending today (or yesterday).
    var streak: Int {
        let cal = Calendar.current
        var day = practiceMinutes[Self.dayKey(.now)] != nil ? Date.now : (cal.date(byAdding: .day, value: -1, to: .now) ?? .now)
        var count = 0
        while practiceMinutes[Self.dayKey(day)] != nil {
            count += 1
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }

    var longestStreak: Int {
        let cal = Calendar(identifier: .gregorian)
        let days = practiceMinutes.keys.compactMap { Self.dayFormatter.date(from: $0) }.sorted()
        var best = 0, run = 0
        var previous: Date?
        for d in days {
            if let p = previous, cal.dateComponents([.day], from: p, to: d).day == 1 { run += 1 } else { run = 1 }
            best = max(best, run)
            previous = d
        }
        return best
    }

    var bestDayMinutes: Int { practiceMinutes.values.max() ?? 0 }

    struct WeekDay: Identifiable {
        let date: Date
        let key: String
        let isFuture: Bool
        let isToday: Bool
        var id: String { key }
    }

    /// Monday to Sunday of this week.
    var weekDays: [WeekDay] {
        var cal = Calendar.current
        cal.firstWeekday = 2
        let today = cal.startOfDay(for: .now)
        guard let monday = cal.dateInterval(of: .weekOfYear, for: today)?.start else { return [] }
        return (0..<7).compactMap { offset in
            guard let d = cal.date(byAdding: .day, value: offset, to: monday) else { return nil }
            return WeekDay(date: d, key: Self.dayKey(d), isFuture: d > today, isToday: cal.isDate(d, inSameDayAs: today))
        }
    }

    // MARK: Projections for the Profile

    var mudrasLearned: Int {
        completedLessons.union(practicedMudras).count
    }

    var adavusPractised: Int {
        attempts.values.filter { !$0.isEmpty }.count
    }

    var pillarProgress: [Pillar: PillarProgress] {
        [
            .adavu: PillarProgress(done: adavusPractised, total: adavuTotal, unit: "adavus practised", singular: "adavu"),
            .mudra: PillarProgress(done: mudrasLearned, total: mudraTotal, unit: "mudras learned", singular: "mudra"),
            .taal: PillarProgress(done: taalSeen.count, total: taalTotal, unit: "rhythms played", singular: "rhythm"),
            .theory: PillarProgress(done: completedModules.count, total: theoryModuleTotal, unit: "lessons done", singular: "lesson")
        ]
    }

    func achievementInputs(partsFinished: Int) -> AchievementInputs {
        AchievementInputs(
            adavusPractised: adavusPractised,
            mudrasLearned: mudrasLearned,
            mudraTotal: mudraTotal,
            jatisPlayed: taalSeen.filter { $0.hasPrefix("j") }.count,
            talasPlayed: taalSeen.filter { $0.hasPrefix("t") }.count,
            partsFinished: partsFinished,
            testsPassed: testsPassed,
            streak: streak,
            adornmentsWorn: AdornmentRules.evaluate(pillarProgress).earned.count
        )
    }

    var totalRecordings: Int { attempts.values.reduce(0) { $0 + $1.count } }

    // MARK: Reset

    func resetAll() {
        bellCount = 0
        attempts = [:]
        RecordingStore.deleteAll()
        readViniyogas = [:]
        completedLessons = []
        practicedMudras = []
        taalSeen = []
        completedModules = []
        bookmarkedModules = []
        testsPassed = 0
        practiceMinutes = [:]
        earnedAdornments = []
        awardedKeys = []
        defaults.removeObject(forKey: storeKey)
    }

    // MARK: Persistence

    private struct Snapshot: Codable {
        var bells = 0
        var keys: [String] = []
        var adornments: [String] = []
        var completedModules: [String] = []
        var bookmarks: [String] = []
        var testsPassed = 0
        var taalSeen: [String] = []
        var practice: [String: Int] = [:]
        var lessons: [String] = []
        var practiced: [String] = []
        var read: [String: [Int]] = [:]
        /// Optional so progress saved before attempts were stored still loads.
        var attempts: [String: [AdavuAttempt]]?
    }

    private nonisolated static func encode(_ k: MudraKey) -> String { "\(k.family):\(k.index)" }

    private nonisolated static func decode(_ s: String) -> MudraKey? {
        let p = s.split(separator: ":").compactMap { Int($0) }
        return p.count == 2 ? MudraKey(family: p[0], index: p[1]) : nil
    }

    private func persist() {
        guard !isRestoring else { return }
        let s = Snapshot(
            bells: bellCount,
            keys: Array(awardedKeys),
            adornments: Array(earnedAdornments),
            completedModules: Array(completedModules),
            bookmarks: Array(bookmarkedModules),
            testsPassed: testsPassed,
            taalSeen: Array(taalSeen),
            practice: practiceMinutes,
            lessons: completedLessons.map(Self.encode),
            practiced: practicedMudras.map(Self.encode),
            read: Dictionary(uniqueKeysWithValues: readViniyogas.map { (Self.encode($0.key), Array($0.value)) }),
            attempts: Dictionary(uniqueKeysWithValues: attempts.map { (String($0.key), $0.value) })
        )
        if let data = try? JSONEncoder().encode(s) { defaults.set(data, forKey: storeKey) }
    }

    private func restore() {
        guard let data = defaults.data(forKey: storeKey),
              let s = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        bellCount = s.bells
        awardedKeys = Set(s.keys)
        earnedAdornments = Set(s.adornments)
        completedModules = Set(s.completedModules)
        bookmarkedModules = Set(s.bookmarks)
        testsPassed = s.testsPassed
        taalSeen = Set(s.taalSeen)
        practiceMinutes = s.practice
        completedLessons = Set(s.lessons.compactMap(Self.decode))
        practicedMudras = Set(s.practiced.compactMap(Self.decode))
        for (k, list) in s.attempts ?? [:] {
            if let adavu = Int(k) { attempts[adavu] = list }
        }
        for (k, v) in s.read {
            if let key = Self.decode(k) { readViniyogas[key] = Set(v) }
        }
    }
}
