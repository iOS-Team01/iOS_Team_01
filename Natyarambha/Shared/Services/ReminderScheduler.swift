//
//  ReminderScheduler.swift
//  Natyarambha
//
//  The daily practice reminder: one repeating local notification at the
//  time chosen in Settings (or onboarding), never more than once a day.
//

import Foundation
import UserNotifications

nonisolated enum ReminderScheduler {
    private static let identifier = "natyam.practice.reminder"

    /// Current permission, without asking.
    static func isAuthorized() async -> Bool {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
    }

    /// Asks for permission to send reminders.
    @discardableResult
    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Schedules or cancels the reminder to match the preferences.
    static func update(isOn: Bool, minutesAfterMidnight: Int) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard isOn, await isAuthorized() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Time to practise"
        content.body = "A short practice keeps the lamp lit."
        content.sound = .default

        var time = DateComponents()
        time.hour = minutesAfterMidnight / 60
        time.minute = minutesAfterMidnight % 60
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }
}
