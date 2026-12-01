//
//  ContentView.swift
//  Natyarambha
//
//  Composition root: builds the services, the view models and the coordinator,
//  then stacks Home and each flow in layers.
//

import SwiftUI

struct ContentView: View {
    @State private var coordinator: AppCoordinator
    @State private var toastCenter: ToastCenter
    @State private var sheetCenter: SheetCenter
    @State private var rewardCenter: RewardCenter
    @State private var progressStore: ProgressStore
    @State private var preferences: AppPreferences

    @State private var homeViewModel: HomeViewModel
    @State private var adavuFlowViewModel: AdavuFlowViewModel
    @State private var mudraFlowViewModel: MudraFlowViewModel
    @State private var taalFlowViewModel: TaalFlowViewModel
    @State private var theoryFlowViewModel: TheoryFlowViewModel
    @State private var profileViewModel: ProfileViewModel
    @State private var recordingsViewModel: RecordingsViewModel
    @State private var onboardingViewModel: OnboardingViewModel

    init() {
        let coord = AppCoordinator()
        let preferences = AppPreferences()
        let accounts = AccountStore()
        let sound = AudioService(preferences: preferences)
        let haptics = HapticService(preferences: preferences)
        let progress = ProgressStore()
        let rewards = RewardCenter()
        let toasts = ToastCenter()
        let sheets = SheetCenter()
        progress.rewards = rewards

        let adavus = DefaultAdavuRepository().adavusSync()
        let families = DefaultMudraRepository().familiesSync()
        let theory = DefaultTheoryRepository().catalogSync()
        progress.configure(theoryModuleTotal: theory.modules.count)

        let theoryVM = TheoryFlowViewModel(
            catalog: theory, navigator: coord, progress: progress,
            toasts: toasts, sheets: sheets, haptics: haptics, sound: sound
        )
        let profileVM = ProfileViewModel(
            progress: progress, preferences: preferences, catalog: theory,
            navigator: coord, toasts: toasts, sheets: sheets
        )
        profileVM.theoryLevel = { if case .part(let n) = theoryVM.level { n } else { 1 } }
        profileVM.accounts = accounts
        // Open Theory at the level the learner chose in onboarding.
        if let level = preferences.experience?.theoryLevel { theoryVM.setLevel(.part(level)) }

        _coordinator = State(wrappedValue: coord)
        _toastCenter = State(wrappedValue: toasts)
        _sheetCenter = State(wrappedValue: sheets)
        _rewardCenter = State(wrappedValue: rewards)
        _progressStore = State(wrappedValue: progress)
        _preferences = State(wrappedValue: preferences)
        _onboardingViewModel = State(wrappedValue: OnboardingViewModel(preferences: preferences, accounts: accounts, sound: sound, haptics: haptics))
        _homeViewModel = State(wrappedValue: HomeViewModel(sound: sound))
        _adavuFlowViewModel = State(wrappedValue: AdavuFlowViewModel(
            adavus: adavus, navigator: coord, progress: progress, toasts: toasts, sheets: sheets, haptics: haptics
        ))
        _mudraFlowViewModel = State(wrappedValue: MudraFlowViewModel(
            families: families, navigator: coord, progress: progress, toasts: toasts, sheets: sheets, sound: sound, haptics: haptics
        ))
        _taalFlowViewModel = State(wrappedValue: TaalFlowViewModel(
            navigator: coord, progress: progress, sheets: sheets,
            sound: RhythmSoundService(preferences: preferences), haptics: haptics
        ))
        _recordingsViewModel = State(wrappedValue: RecordingsViewModel(
            adavus: adavus, navigator: coord, progress: progress, toasts: toasts, sheets: sheets
        ))
        _theoryFlowViewModel = State(wrappedValue: theoryVM)
        _profileViewModel = State(wrappedValue: profileVM)
    }

    var body: some View {
        let palette = ThemePalette.forMode(coordinator.mode)

        ZStack {
            palette.bg
                .ignoresSafeArea()

            screenLayers

            AppSheetHost()
                .zIndex(50)

            RewardOverlay()
                .environment(\.palette, .learn)
                .zIndex(58)

            ToastHost()
                .zIndex(60)

            // First-launch welcome tour, over everything.
            if !preferences.hasCompletedOnboarding {
                OnboardingView(viewModel: onboardingViewModel)
                    .transition(.opacity.combined(with: .scale(scale: 1.04)))
                    .allowsHitTesting(!preferences.hasCompletedOnboarding)
                    .zIndex(80)
            }
        }
        .animation(.easeInOut(duration: 0.6), value: preferences.hasCompletedOnboarding)
        .onChange(of: preferences.hasCompletedOnboarding) { _, completed in
            if !completed {
                onboardingViewModel.restart()
            } else if let level = preferences.experience?.theoryLevel {
                theoryFlowViewModel.setLevel(.part(level))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(.dark)
        .environment(\.palette, palette)
        .environment(toastCenter)
        .environment(sheetCenter)
        .environment(rewardCenter)
        .onAppear { setupNavigation() }
    }

    // MARK: - Layers

    @ViewBuilder
    private var screenLayers: some View {
        // Home recedes while any flow is open. It always uses the Learn theme.
        HomeView(
            viewModel: homeViewModel,
            bellCount: progressStore.bellCount,
            profileProgress: profileViewModel.ringFraction,
            onProfile: { coordinator.openProfile() }
        )
        .environment(\.palette, .learn)
        // Fully hidden once covered, so it can't show through at the edges.
        .offset(x: coordinator.isFlowOpen ? -100 : 0)
        .opacity(coordinator.isFlowOpen ? 0 : 1)
        .allowsHitTesting(!coordinator.isFlowOpen)
        .animation(AppCoordinator.slide, value: coordinator.isFlowOpen)
        .zIndex(1)

        FlowStack(stack: coordinator.adavuStack) { route in
            adavuScreen(route)
        }
        .zIndex(10)

        FlowStack(stack: coordinator.mudraStack) { route in
            mudraScreen(route)
        }
        .zIndex(11)

        FlowStack(stack: coordinator.taalStack) { route in
            taalScreen(route)
        }
        .environment(\.palette, .learn)
        .zIndex(12)

        FlowStack(stack: coordinator.theoryStack) { route in
            theoryScreen(route)
        }
        .environment(\.palette, .learn)
        .zIndex(13)

        FlowStack(stack: coordinator.profileStack) { route in
            profileScreen(route)
        }
        .environment(\.palette, .learn)
        .zIndex(14)

        FlowStack(stack: coordinator.recordingsStack) { route in
            recordingsScreen(route)
        }
        .zIndex(15)

        // Full-screen camera overlays (slide up from bottom)
        if coordinator.isAdavuCameraPresented {
            AdavuCameraView(recording: adavuFlowViewModel.recording)
                .transition(.move(edge: .bottom))
                .zIndex(30)
        }

        if coordinator.isMudraCameraPresented {
            MudraCameraView(viewModel: mudraFlowViewModel)
                .transition(.move(edge: .bottom))
                .zIndex(31)
        }

        // Lessons and tests: one cover whose screen swaps in place.
        if coordinator.isTheoryStudyPresented, let study = theoryFlowViewModel.study {
            TheoryStudyCover(study: study)
                .environment(\.palette, .learn)
                .transition(.move(edge: .bottom))
                .zIndex(32)
        }
    }

    // MARK: - Screens

    @ViewBuilder
    private func adavuScreen(_ route: AdavuRoute) -> some View {
        switch route {
        case .ring: AdavuRingView(viewModel: adavuFlowViewModel)
        case .variations: AdavuVariationsView(viewModel: adavuFlowViewModel)
        case .detail: AdavuDetailView(viewModel: adavuFlowViewModel)
        case .attempts: AdavuAttemptsView(viewModel: adavuFlowViewModel)
        }
    }

    @ViewBuilder
    private func mudraScreen(_ route: MudraRoute) -> some View {
        switch route {
        case .landing: MudraLandingView(viewModel: mudraFlowViewModel)
        case .globe: MudraGlobeView(viewModel: mudraFlowViewModel)
        case .detail: MudraDetailView(viewModel: mudraFlowViewModel)
        case .viniyoga: ViniyogaDetailView(viewModel: mudraFlowViewModel)
        }
    }

    @ViewBuilder
    private func taalScreen(_ route: TaalRoute) -> some View {
        switch route {
        case .landing: TaalLandingView(viewModel: taalFlowViewModel)
        default: TaalPlayerView(viewModel: taalFlowViewModel, route: route)
        }
    }

    @ViewBuilder
    private func theoryScreen(_ route: TheoryRoute) -> some View {
        switch route {
        case .hub: TheoryHubView(viewModel: theoryFlowViewModel)
        case .part(let number): TheoryPartView(viewModel: theoryFlowViewModel, partNumber: number)
        case .section(let id): TheorySectionView(viewModel: theoryFlowViewModel, sectionID: id)
        }
    }

    @ViewBuilder
    private func profileScreen(_ route: ProfileRoute) -> some View {
        switch route {
        case .profile: ProfileView(viewModel: profileViewModel)
        case .adornments: AdornmentsView(viewModel: profileViewModel)
        case .achievements: AchievementsView(viewModel: profileViewModel)
        case .settings: SettingsView(viewModel: profileViewModel)
        }
    }

    @ViewBuilder
    private func recordingsScreen(_ route: RecordingsRoute) -> some View {
        switch route {
        case .library: RecordingsLibraryView(viewModel: recordingsViewModel)
        case .player: RecordingPlayerView(viewModel: recordingsViewModel)
        }
    }

    // MARK: - Wiring

    private func setupNavigation() {
        homeViewModel.setActive(true)
        homeViewModel.onOpenSection = { [weak coordinator] index in
            guard let coordinator else { return }
            switch index {
            case 0: coordinator.openAdavu()
            case 1: coordinator.openMudra()
            case 2: coordinator.openTaal()
            default: coordinator.openTheory()
            }
        }

        coordinator.onOpenPillar = { [weak coordinator] pillar in
            switch pillar {
            case .adavu: coordinator?.openAdavu()
            case .mudra: coordinator?.openMudra()
            case .taal: coordinator?.openTaal()
            case .theory: coordinator?.openTheory()
            }
        }
        coordinator.onConfigureRecordings = { [recordingsViewModel] adavu, playing in
            recordingsViewModel.filter = adavu
            recordingsViewModel.playingID = playing
        }
        coordinator.onOpenTheoryLesson = { [theoryFlowViewModel] id in
            theoryFlowViewModel.openLesson(id: id)
        }

        // "See" on a new-adornment banner jumps to that ornament on the dancer.
        rewardCenter.onOpenAdornment = { [coordinator, profileViewModel] id in
            coordinator.closeAllFlows()
            coordinator.openProfile()
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                profileViewModel.showAdornment(id)
            }
        }
    }
}

#Preview {
    ContentView()
}

#Preview("After onboarding") {
    let prefs = AppPreferences()
    prefs.hasCompletedOnboarding = true
    return ContentView()
}
