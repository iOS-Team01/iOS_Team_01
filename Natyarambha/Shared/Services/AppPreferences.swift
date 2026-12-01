//
//  AppPreferences.swift
//  Natyarambha
//
//  Settings the Profile edits and the services read. Lives in Shared so audio
//  and haptics can honour it without importing the Profile feature.
//

import Foundation
import Observation

@Observable
final class AppPreferences {
    var displayName = "" { didSet { save() } }
    /// Days a week the learner wants to practise (1...7).
    var weeklyGoal = 4 { didSet { save() } }
    var remindersOn = true { didSet { save() } }
    /// Minutes after midnight.
    var reminderMinutes = 18 * 60 + 30 { didSet { save() } }
    var hapticsOn = true { didSet { save() } }
    var soundsOn = true { didSet { save() } }
    /// The welcome tour has been seen (or skipped).
    var hasCompletedOnboarding = false { didSet { save() } }
    /// Onboarding answers: experience level, pillars to start with, and the
    /// part of the day the learner practises.
    var experience: PracticeExperience? { didSet { save() } }
    var focusPillars: [String] = [] { didSet { save() } }
    var practiceTime: PracticeTime? { didSet { save() } }

    private let defaults: UserDefaults
    private let key = "natyam.preferences.v1"
    private var isLoading = true

    private struct Stored: Codable {
        var displayName: String
        var weeklyGoal: Int
        var remindersOn: Bool
        var reminderMinutes: Int
        var hapticsOn: Bool
        var soundsOn: Bool
        /// Optional so preferences saved before onboarding existed still load.
        var hasCompletedOnboarding: Bool?
        var experience: PracticeExperience?
        var focusPillars: [String]?
        var practiceTime: PracticeTime?
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key), let s = try? JSONDecoder().decode(Stored.self, from: data) {
            displayName = s.displayName
            weeklyGoal = s.weeklyGoal
            remindersOn = s.remindersOn
            reminderMinutes = s.reminderMinutes
            hapticsOn = s.hapticsOn
            soundsOn = s.soundsOn
            hasCompletedOnboarding = s.hasCompletedOnboarding ?? false
            experience = s.experience
            focusPillars = s.focusPillars ?? []
            practiceTime = s.practiceTime
        }
        isLoading = false
    }

    /// Reminder time as a `Date` today, for a time picker.
    var reminderDate: Date {
        get {
            Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: .now) ?? .now
        }
        set {
            let c = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            reminderMinutes = (c.hour ?? 18) * 60 + (c.minute ?? 30)
        }
    }

    func reset() {
        defaults.removeObject(forKey: key)
        isLoading = true
        displayName = ""
        weeklyGoal = 4
        remindersOn = true
        reminderMinutes = 18 * 60 + 30
        hapticsOn = true
        soundsOn = true
        isLoading = false
    }

    private func save() {
        guard !isLoading else { return }
        let s = Stored(displayName: displayName, weeklyGoal: weeklyGoal, remindersOn: remindersOn,
                       reminderMinutes: reminderMinutes, hapticsOn: hapticsOn, soundsOn: soundsOn,
                       hasCompletedOnboarding: hasCompletedOnboarding,
                       experience: experience, focusPillars: focusPillars, practiceTime: practiceTime)
        if let data = try? JSONEncoder().encode(s) { defaults.set(data, forKey: key) }
    }
}

/// How much Bharatanatyam the learner has done (asked during onboarding).
nonisolated enum PracticeExperience: String, Codable, CaseIterable, Sendable {
    case new, fewClasses, regular, exams

    var title: String {
        switch self {
        case .new: "I'm new to it"
        case .fewClasses: "I've had a few classes"
        case .regular: "I train regularly"
        case .exams: "I'm preparing for exams"
        }
    }

    var detail: String {
        switch self {
        case .new: "Start from the first steps"
        case .fewClasses: "Build on the basics"
        case .regular: "Refine and go further"
        case .exams: "Every level, with tests"
        }
    }

    /// Theory level to open on (nil: all levels).
    var theoryLevel: Int? {
        switch self {
        case .new: 1
        case .fewClasses: 2
        case .regular: 3
        case .exams: nil
        }
    }
}

/// When the learner usually practises; sets the reminder time.
nonisolated enum PracticeTime: String, Codable, CaseIterable, Sendable {
    case morning, afternoon, evening, night

    var title: String {
        switch self {
        case .morning: "Morning"
        case .afternoon: "Afternoon"
        case .evening: "Evening"
        case .night: "Night"
        }
    }

    /// Reminder time, minutes after midnight.
    var reminderMinutes: Int {
        switch self {
        case .morning: 7 * 60
        case .afternoon: 13 * 60
        case .evening: 18 * 60 + 30
        case .night: 21 * 60
        }
    }

    var timeText: String {
        let h = reminderMinutes / 60, m = reminderMinutes % 60
        let hour12 = h % 12 == 0 ? 12 : h % 12
        return String(format: "%d:%02d %@", hour12, m, h < 12 ? "AM" : "PM")
    }
}
