//
//  AppCoordinator.swift
//  Natyarambha
//
//  Owns app-wide navigation: the Learn/Practice mode and one stack of pushed
//  screens per flow (Adavu, Mudra, Taal, Theory, Profile). Features talk to it
//  only through their `…Navigating` protocols.
//

import SwiftUI

@Observable
@MainActor
final class AppCoordinator: AdavuNavigating, MudraNavigating, TaalNavigating, TheoryNavigating, ProfileNavigating, RecordingsNavigating {
    var mode: LearningMode = .learn

    var adavuStack: [AdavuRoute] = []
    var mudraStack: [MudraRoute] = []
    var taalStack: [TaalRoute] = []
    var theoryStack: [TheoryRoute] = []
    var profileStack: [ProfileRoute] = []
    var recordingsStack: [RecordingsRoute] = []

    var isAdavuCameraPresented = false
    var isMudraCameraPresented = false
    var isTheoryStudyPresented = false

    /// Called after the Profile closes, to open a pillar.
    var onOpenPillar: ((Pillar) -> Void)?
    var onOpenTheoryLesson: ((String) -> Void)?
    /// Sets the recordings filter and the take to play before they open.
    var onConfigureRecordings: ((_ adavu: Int?, _ playing: UUID?) -> Void)?

    static let slide = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.45)
    static let cover = Animation.timingCurve(0.32, 0.72, 0, 1, duration: 0.5)

    /// True while any flow is open above Home.
    var isFlowOpen: Bool {
        !adavuStack.isEmpty || !mudraStack.isEmpty || !taalStack.isEmpty || !theoryStack.isEmpty
            || !profileStack.isEmpty || !recordingsStack.isEmpty
    }

    func toggleMode() {
        withAnimation(.timingCurve(0.32, 0.72, 0, 1, duration: 0.52)) {
            mode = mode.toggled
        }
    }

    // MARK: Opening flows from Home

    func openAdavu() { withAnimation(Self.slide) { adavuStack = [.ring] } }
    func openMudra() { withAnimation(Self.slide) { mudraStack = [.landing] } }

    func openTaal() {
        withAnimation(Self.slide) {
            mode = .learn
            taalStack = [.landing]
        }
    }

    func openTheory() {
        withAnimation(Self.slide) {
            mode = .learn
            theoryStack = [.hub]
        }
    }

    func openProfile() {
        withAnimation(Self.slide) {
            mode = .learn
            profileStack = [.profile]
        }
    }

    /// Dismisses every flow (used when a reward banner jumps to the Profile).
    func closeAllFlows() {
        withAnimation(Self.slide) {
            adavuStack = []
            mudraStack = []
            taalStack = []
            theoryStack = []
            recordingsStack = []
            isAdavuCameraPresented = false
            isMudraCameraPresented = false
            isTheoryStudyPresented = false
        }
    }

    // MARK: AdavuNavigating

    func push(_ route: AdavuRoute) {
        guard adavuStack.last != route else { return }
        withAnimation(Self.slide) { adavuStack.append(route) }
    }

    func popAdavu() {
        withAnimation(Self.slide) { _ = adavuStack.popLast() }
    }

    func isShowing(_ route: AdavuRoute) -> Bool {
        adavuStack.contains(route)
    }

    func presentAdavuCamera() {
        withAnimation(Self.slide) { isAdavuCameraPresented = true }
    }

    // MARK: MudraNavigating

    func pushMudra(_ route: MudraRoute) {
        guard mudraStack.last != route else { return }
        withAnimation(Self.slide) { mudraStack.append(route) }
    }

    func popMudra() {
        withAnimation(Self.slide) { _ = mudraStack.popLast() }
    }

    func popToMudraGlobe() {
        withAnimation(Self.slide) {
            if let firstIndex = mudraStack.firstIndex(of: .globe) {
                mudraStack = Array(mudraStack.prefix(through: firstIndex))
            } else {
                mudraStack = [.landing, .globe]
            }
        }
    }

    func presentMudraCamera() {
        withAnimation(Self.slide) { isMudraCameraPresented = true }
    }

    func dismissCover() {
        withAnimation(Self.slide) {
            isAdavuCameraPresented = false
            isMudraCameraPresented = false
        }
    }

    // MARK: TaalNavigating

    func pushTaal(_ route: TaalRoute) {
        guard taalStack.last != route else { return }
        withAnimation(Self.slide) { taalStack.append(route) }
    }

    func popTaal() {
        withAnimation(Self.slide) { _ = taalStack.popLast() }
    }

    // MARK: TheoryNavigating

    func pushTheory(_ route: TheoryRoute) {
        guard theoryStack.last != route else { return }
        withAnimation(Self.slide) { theoryStack.append(route) }
    }

    func popTheory() {
        withAnimation(Self.slide) { _ = theoryStack.popLast() }
    }

    func presentTheoryStudy() {
        withAnimation(Self.cover) { isTheoryStudyPresented = true }
    }

    func dismissTheoryStudy() {
        withAnimation(Self.cover) { isTheoryStudyPresented = false }
    }

    // MARK: ProfileNavigating

    func pushProfile(_ route: ProfileRoute) {
        guard profileStack.last != route else { return }
        withAnimation(Self.slide) { profileStack.append(route) }
    }

    func popProfile() {
        withAnimation(Self.slide) { _ = profileStack.popLast() }
    }

    func closeProfile() {
        withAnimation(Self.slide) { profileStack = [] }
    }

    func openPillar(_ pillar: Pillar) {
        closeProfile()
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(200))
            self?.onOpenPillar?(pillar)
        }
    }

    func openTheoryLesson(id: String) {
        onOpenTheoryLesson?(id)
    }

    // MARK: Recordings

    /// Opens the library, or straight onto one take's player.
    func openRecordings(adavu: Int?, playing: UUID?) {
        onConfigureRecordings?(adavu, playing)
        withAnimation(Self.slide) {
            recordingsStack = playing.map { [.player($0)] } ?? [.library]
        }
    }

    func pushRecordings(_ route: RecordingsRoute) {
        guard recordingsStack.last != route else { return }
        withAnimation(Self.slide) { recordingsStack.append(route) }
    }

    func popRecordings() {
        withAnimation(Self.slide) { _ = recordingsStack.popLast() }
    }

    func practiceAdavus() {
        withAnimation(Self.slide) {
            recordingsStack = []
            profileStack = []
            mode = .practice
            if adavuStack.isEmpty { adavuStack = [.ring] }
        }
    }
}

/// Renders a stack of pushed screens: each new screen slides in from the
/// right while the one beneath recedes and fades out. Every screen gets a
/// solid, full-bleed backing, and covered screens are fully hidden, so
/// nothing underneath can show through at the screen edges (on device the
/// strip behind the home indicator otherwise revealed the Home rope).
struct FlowStack<Route: Hashable, Screen: View>: View {
    @Environment(\.palette) private var palette
    let stack: [Route]
    @ViewBuilder var screen: (Route) -> Screen

    var body: some View {
        ZStack {
            ForEach(Array(stack.enumerated()), id: \.element) { index, route in
                let covered = index < stack.count - 1
                screen(route)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(palette.bg.ignoresSafeArea())
                    .offset(x: covered ? -100 : 0)
                    .opacity(covered ? 0 : 1)
                    .animation(AppCoordinator.slide, value: covered)
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .trailing)))
                    .zIndex(Double(index))
            }
        }
    }
}
