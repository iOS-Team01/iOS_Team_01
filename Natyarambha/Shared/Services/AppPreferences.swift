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
                       reminderMinutes: reminderMinutes, hapticsOn: hapticsOn, soundsOn: soundsOn)
        if let data = try? JSONEncoder().encode(s) { defaults.set(data, forKey: key) }
    }
}
