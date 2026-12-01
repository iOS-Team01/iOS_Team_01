//
//  OnboardingStep.swift
//  Natyarambha
//

import Foundation

/// The pages of the welcome tour, in order.
nonisolated enum OnboardingStep: Int, CaseIterable, Sendable {
    case welcome
    case pillars
    case modes
    case signIn
    case questions
    case permissions
    case ready

    var next: OnboardingStep? { OnboardingStep(rawValue: rawValue + 1) }
    var previous: OnboardingStep? { OnboardingStep(rawValue: rawValue - 1) }
    var isLast: Bool { next == nil }
}

/// One pop-up question card on the questions step.
nonisolated enum OnboardingQuestion: Hashable, Sendable {
    /// Only asked when sign-in didn't give us a name.
    case name
    case experience
    case focus
    case practiceTime
    case weeklyGoal
    case soundAndTouch
}

/// State of a system permission as shown on the permissions page.
nonisolated enum PermissionState: Sendable {
    case unknown, allowed, denied
}
