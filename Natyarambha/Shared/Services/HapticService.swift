//
//  HapticService.swift
//  Natyarambha
//
//  Stands in for the prototype's `vib(...)` calls.
//

import UIKit

protocol HapticPlaying {
    /// Light tick (selection change, segment tap).
    func tick()
    /// Medium tap (medallion press).
    func tap()
    /// Success pattern (mark read, lesson complete, mudra held).
    func success()
}

struct HapticService: HapticPlaying {
    var preferences: AppPreferences?

    private var isOn: Bool { preferences?.hapticsOn ?? true }

    func tick() {
        guard isOn else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    func tap() {
        guard isOn else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func success() {
        guard isOn else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
