//
//  OnboardingView.swift
//  Natyarambha
//
//  The welcome tour shown on first launch. One page at a time slides in;
//  a row of small bells at the bottom fills in as the learner moves on.
//

import SwiftUI

struct OnboardingView: View {
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        // The modes page previews the Practice palette live.
        let palette = viewModel.step == .modes ? ThemePalette.forMode(viewModel.demoMode) : .learn

        ZStack {
            OnboardingBackdrop()

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                ZStack {
                    page(viewModel.step)
                        .id(viewModel.step)
                        .transition(.asymmetric(
                            insertion: .move(edge: viewModel.isGoingForward ? .trailing : .leading).combined(with: .opacity),
                            removal: .move(edge: viewModel.isGoingForward ? .leading : .trailing).combined(with: .opacity)
                        ))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomBar
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
        }
        .environment(\.palette, palette)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func page(_ step: OnboardingStep) -> some View {
        switch step {
        case .welcome: WelcomePage(viewModel: viewModel)
        case .pillars: PillarsPage()
        case .modes: ModesPage(viewModel: viewModel)
        case .signIn: SignInPage(viewModel: viewModel)
        case .questions: QuestionsPage(viewModel: viewModel)
        case .permissions: PermissionsPage(viewModel: viewModel)
        case .ready: ReadyPage(viewModel: viewModel)
        }
    }

    // MARK: Chrome

    private var topBar: some View {
        HStack {
            if (viewModel.step.previous != nil || viewModel.questionIndex > 0) && !viewModel.step.isLast {
                GlassIconButton(icon: .back, accessibilityLabel: "Back") { viewModel.back() }
            } else {
                NavBarSpacer()
            }
            Spacer()
            if !viewModel.step.isLast {
                Button("Skip") { viewModel.skip() }
                    .cssFont(17, .semibold)
                    .foregroundStyle(Color(hex: 0xE8BD7E))
                    .frame(minHeight: 44)
                    .padding(.horizontal, 8)
                    .accessibilityHint("Skips the welcome tour")
            }
        }
        .frame(height: 44)
    }

    private var bottomBar: some View {
        VStack(spacing: 18) {
            BellProgress(current: viewModel.step.rawValue, total: OnboardingStep.allCases.count)
            PrimaryButton(viewModel.continueTitle) { viewModel.next() }
        }
    }
}

/// Deep red-black backdrop with a soft gold glow and faint arcs, like Home.
struct OnboardingBackdrop: View {
    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            palette.bg
            RadialGradient(colors: [palette.c1.opacity(0.55), .clear], center: UnitPoint(x: 0.5, y: 0.32),
                           startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Color(r: 217, g: 164, b: 65, a: 0.18), .clear], center: UnitPoint(x: 0.5, y: 0.1),
                           startRadius: 0, endRadius: 260)
            Canvas { ctx, size in
                for (c, r) in [(CGPoint(x: size.width * 0.37, y: size.height * 0.64), 190.0),
                               (CGPoint(x: size.width * 0.82, y: size.height * 0.54), 330.0),
                               (CGPoint(x: size.width * 1.02, y: size.height * 0.13), 300.0)] {
                    ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                               with: .color(Color(r: 232, g: 189, b: 126, a: 0.1)), lineWidth: 1)
                }
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.5), value: palette)
    }
}

/// A row of little bells; those already passed are lit gold.
struct BellProgress: View {
    let current: Int
    let total: Int

    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<total, id: \.self) { i in
                BellImage()
                    .scaledToFit()
                    .frame(width: i == current ? 20 : 14, height: i == current ? 24 : 17)
                    .saturation(i <= current ? 1 : 0)
                    .opacity(i <= current ? 1 : 0.35)
                    .animation(.timingCurve(0.3, 1.4, 0.5, 1, duration: 0.4), value: current)
            }
        }
        .frame(height: 26)
        .accessibilityElement()
        .accessibilityLabel("Step \(current + 1) of \(total)")
    }
}

/// Content that hangs from its top edge and sways gently.
struct Swaying<Content: View>: View {
    var degrees: Double = 3
    var period: Double = 4
    var phase: Double = 0
    @ViewBuilder var content: () -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            content()
                .rotationEffect(.degrees(reduceMotion ? 0 : degrees * sin((t + phase) / period * 2 * .pi)), anchor: .top)
        }
    }
}

/// Shared page layout: art on top, then eyebrow, title and text.
struct OnboardingPage<Art: View, Extra: View>: View {
    @Environment(\.palette) private var palette
    let eyebrow: String
    let title: String
    let message: String
    @ViewBuilder var art: () -> Art
    @ViewBuilder var extra: () -> Extra

    @State private var shown = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                art()
                    .frame(maxWidth: .infinity)
                    .opacity(shown ? 1 : 0)
                    .scaleEffect(shown ? 1 : 0.94)

                VStack(alignment: .leading, spacing: 6) {
                    EyebrowText(text: eyebrow)
                    Text(title)
                        .font(.system(size: 38, weight: .light))
                        .tracking(-0.76)
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    SubtitleText(text: message)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.top, 18)
                .opacity(shown ? 1 : 0)
                .offset(y: shown ? 0 : 12)

                extra()
                    .padding(.top, 18)
                    .opacity(shown ? 1 : 0)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onAppear {
            withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.7).delay(0.12)) { shown = true }
        }
    }
}

extension OnboardingPage where Extra == EmptyView {
    init(eyebrow: String, title: String, message: String, @ViewBuilder art: @escaping () -> Art) {
        self.eyebrow = eyebrow
        self.title = title
        self.message = message
        self.art = art
        self.extra = Self.noExtra
    }

    private static func noExtra() -> EmptyView { EmptyView() }
}

#Preview("Welcome") {
    OnboardingView(viewModel: OnboardingViewModel(preferences: AppPreferences(), accounts: AccountStore(), sound: AudioService(), haptics: HapticService()))
}

#Preview("Pages") {
    @Previewable @State var step = 1
    let viewModel = OnboardingViewModel(preferences: AppPreferences(), accounts: AccountStore(), sound: AudioService(), haptics: HapticService())
    for _ in 0..<step { viewModel.next() }
    return OnboardingView(viewModel: viewModel)
}
