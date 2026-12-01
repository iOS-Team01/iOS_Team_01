//
//  OnboardingViewModel.swift
//  Natyarambha
//
//  The first-launch welcome: introduces the four pillars and the
//  Learn/Practice modes, signs the learner in (Apple, email on device, or
//  guest), asks a few pop-up questions that set up practice preferences, and
//  asks for camera, microphone and notification access.
//

import SwiftUI
import AVFoundation
import AuthenticationServices
import Observation

@Observable
final class OnboardingViewModel {
    let preferences: AppPreferences
    let accounts: AccountStore

    private(set) var step: OnboardingStep = .welcome
    /// Direction of the last change, for the slide transition.
    private(set) var isGoingForward = true
    /// The Learn/Practice demo on the modes page.
    var demoMode: LearningMode = .learn

    // Sign in
    var emailName = ""
    var emailAddress = ""
    var isEmailFormShown = false
    private(set) var signInMessage: String?

    // Questions
    private(set) var questionIndex = 0

    // Permissions
    private(set) var camera: PermissionState = .unknown
    private(set) var microphone: PermissionState = .unknown
    private(set) var notifications: PermissionState = .unknown

    /// Called when the tour ends.
    var onFinish: (() -> Void)?

    private let sound: SoundPlaying
    private let haptics: HapticPlaying

    init(preferences: AppPreferences, accounts: AccountStore, sound: SoundPlaying, haptics: HapticPlaying) {
        self.preferences = preferences
        self.accounts = accounts
        self.sound = sound
        self.haptics = haptics
        refreshPermissions()
    }

    // MARK: Paging

    var continueTitle: String {
        switch step {
        case .welcome: return "Begin"
        case .signIn: return accounts.isSignedIn ? "Continue" : "Continue as guest"
        case .questions: return questionIndex < questions.count - 1 ? "Next" : "Continue"
        case .ready: return "Enter Natyam"
        default: return "Continue"
        }
    }

    func next() {
        haptics.tick()
        if step == .signIn && !accounts.isSignedIn { accounts.continueAsGuest() }
        if step == .questions && questionIndex < questions.count - 1 {
            isGoingForward = true
            withAnimation(.timingCurve(0.3, 1.2, 0.5, 1, duration: 0.5)) { questionIndex += 1 }
            return
        }
        guard let next = step.next else { finish(); return }
        isGoingForward = true
        if next == .questions { questionIndex = 0 }
        withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.5)) { step = next }
        if next == .ready { sound.chime() }
    }

    func back() {
        if step == .questions && questionIndex > 0 {
            isGoingForward = false
            withAnimation(.timingCurve(0.3, 1.2, 0.5, 1, duration: 0.5)) { questionIndex -= 1 }
            return
        }
        guard let previous = step.previous else { return }
        isGoingForward = false
        withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.5)) { step = previous }
    }

    /// Skips the tour, keeping whatever has been set so far.
    func skip() {
        if !accounts.isSignedIn { accounts.continueAsGuest() }
        finish()
    }

    /// Resets the tour back to the first page (used when reopened from Settings).
    func restart() {
        step = .welcome
        questionIndex = 0
        isGoingForward = true
        refreshPermissions()
    }

    func finish() {
        withAnimation(.easeInOut(duration: 0.6)) {
            preferences.hasCompletedOnboarding = true
        }
        let on = preferences.remindersOn, minutes = preferences.reminderMinutes
        Task { await ReminderScheduler.update(isOn: on, minutesAfterMidnight: minutes) }
        onFinish?()
    }

    // MARK: Sign in

    /// Configures the Apple request: name and email, shared only once.
    func prepareAppleRequest(_ request: ASAuthorizationAppleIDRequest) {
        request.requestedScopes = [.fullName, .email]
        signInMessage = nil
    }

    func handleApple(_ result: Result<ASAuthorization, any Error>) {
        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential else { return }
            let name = [credential.fullName?.givenName, credential.fullName?.familyName]
                .compactMap { $0 }.joined(separator: " ")
            accounts.signInWithApple(userID: credential.user, name: name, email: credential.email)
            adoptAccountName()
            sound.chime()
            next()
        case .failure(let error):
            let code = (error as? ASAuthorizationError)?.code
            if code == .canceled { return }
            // Error 1000 means the Sign in with Apple capability isn't enabled.
            signInMessage = code == .unknown
                ? "Sign in with Apple isn't set up for this build yet. Use email or continue as a guest."
                : "Sign in with Apple didn't work. Please try again, or use email."
        }
    }

    var canSignInWithEmail: Bool {
        !emailName.trimmingCharacters(in: .whitespaces).isEmpty && AccountStore.isValidEmail(emailAddress)
    }

    func signInWithEmail() {
        guard canSignInWithEmail else {
            signInMessage = "Enter your name and a valid email address."
            return
        }
        accounts.signInWithEmail(name: emailName, email: emailAddress)
        adoptAccountName()
        signInMessage = nil
        next()
    }

    private func adoptAccountName() {
        if let name = accounts.account?.name, !name.isEmpty, preferences.displayName.isEmpty {
            preferences.displayName = name
        }
    }

    // MARK: Questions

    /// The cards to ask; the name question only when we don't have one.
    var questions: [OnboardingQuestion] {
        var list: [OnboardingQuestion] = []
        if preferences.displayName.trimmingCharacters(in: .whitespaces).isEmpty && accounts.account?.name.isEmpty != false {
            list.append(.name)
        }
        list += [.experience, .focus, .practiceTime, .weeklyGoal, .soundAndTouch]
        return list
    }

    var currentQuestion: OnboardingQuestion {
        questions[safe: questionIndex] ?? .experience
    }

    func setExperience(_ e: PracticeExperience) {
        haptics.tick()
        preferences.experience = e
    }

    func toggleFocus(_ pillar: Pillar) {
        haptics.tick()
        var list = preferences.focusPillars
        if let i = list.firstIndex(of: pillar.rawValue) { list.remove(at: i) } else { list.append(pillar.rawValue) }
        preferences.focusPillars = list
    }

    func isFocused(_ pillar: Pillar) -> Bool { preferences.focusPillars.contains(pillar.rawValue) }

    /// Choosing a time sets the reminder to it.
    func setPracticeTime(_ time: PracticeTime) {
        haptics.tick()
        preferences.practiceTime = time
        preferences.reminderMinutes = time.reminderMinutes
        if !preferences.remindersOn { setReminders(true) }
    }

    func setGoal(_ days: Int) {
        haptics.tick()
        preferences.weeklyGoal = max(1, min(7, days))
    }

    func setSounds(_ on: Bool) {
        preferences.soundsOn = on
        if on { sound.jingle(velocity: 0.6) }
    }

    func setHaptics(_ on: Bool) {
        preferences.hapticsOn = on
        if on { haptics.tap() }
    }

    /// Turning the reminder on asks for notification permission.
    func setReminders(_ on: Bool) {
        preferences.remindersOn = on
        if on && notifications != .allowed { requestNotifications() }
    }

    // MARK: Delights

    func ringBell() {
        sound.jingle(velocity: 0.8)
        haptics.tap()
    }

    func toggleDemoMode() {
        haptics.tick()
        withAnimation(.timingCurve(0.32, 0.72, 0, 1, duration: 0.52)) { demoMode = demoMode.toggled }
    }

    var greetingName: String {
        let name = preferences.displayName.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? "dancer" : name.components(separatedBy: " ").first ?? name
    }

    // MARK: Permissions

    func refreshPermissions() {
        camera = Self.state(AVCaptureDevice.authorizationStatus(for: .video))
        microphone = Self.state(AVCaptureDevice.authorizationStatus(for: .audio))
        Task { [weak self] in
            let allowed = await ReminderScheduler.isAuthorized()
            guard let self else { return }
            if allowed { self.notifications = .allowed }
        }
    }

    func requestCamera() {
        Task { [weak self] in
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            self?.camera = granted ? .allowed : .denied
        }
    }

    func requestMicrophone() {
        Task { [weak self] in
            let granted = await AVCaptureDevice.requestAccess(for: .audio)
            self?.microphone = granted ? .allowed : .denied
        }
    }

    func requestNotifications() {
        Task { [weak self] in
            let granted = await ReminderScheduler.requestAuthorization()
            self?.notifications = granted ? .allowed : .denied
            if !granted { self?.preferences.remindersOn = false }
        }
    }

    private static func state(_ status: AVAuthorizationStatus) -> PermissionState {
        switch status {
        case .authorized: .allowed
        case .denied, .restricted: .denied
        default: .unknown
        }
    }
}
