//
//  OnboardingPages.swift
//  Natyarambha
//
//  The individual pages of the welcome tour.
//

import SwiftUI

// MARK: - 1. Welcome

struct WelcomePage: View {
    @Environment(\.palette) private var palette
    let viewModel: OnboardingViewModel

    @State private var rung = 0

    var body: some View {
        OnboardingPage(
            eyebrow: "Welcome to Natyam",
            title: "Every dance begins with a single bell.",
            message: "Learn Bharatanatyam step by step: footwork, gestures, rhythm and theory. Tap the bell to ring it."
        ) {
            Swaying(degrees: 4, period: 4.5) {
                VStack(spacing: -8) {
                    BraidedRopeView.vertical(thickness: 12)
                        .frame(width: 24, height: 170)
                    Button {
                        rung += 1
                        viewModel.ringBell()
                    } label: {
                        BellImage()
                            .scaledToFit()
                            .frame(width: 128, height: 152)
                            .shadow(color: Color(r: 240, g: 170, b: 60, a: 0.45), radius: 30)
                    }
                    .buttonStyle(.plain)
                    .keyframeAnimator(initialValue: 0.0, trigger: rung) { view, angle in
                        view.rotationEffect(.degrees(angle), anchor: .top)
                    } keyframes: { _ in
                        KeyframeTrack {
                            CubicKeyframe(14, duration: 0.12)
                            CubicKeyframe(-10, duration: 0.16)
                            CubicKeyframe(5, duration: 0.16)
                            CubicKeyframe(0, duration: 0.2)
                        }
                    }
                    .accessibilityLabel("Ring the bell")
                }
            }
            .frame(height: 300, alignment: .top)
            .padding(.top, -8)
        }
    }
}

// MARK: - 2. Pillars

struct PillarsPage: View {
    @Environment(\.palette) private var palette

    private let pillars: [(title: String, line: String, icon: AppIconKind)] = [
        ("Adavus", "Footwork, recorded and compared", .feet),
        ("Mudras", "Hand gestures, checked by camera", .hand),
        ("Taal", "Rhythm cycles you can hear", .music),
        ("Theory", "The syllabus, with tests", .book)
    ]

    @State private var shown = false

    var body: some View {
        OnboardingPage(
            eyebrow: "Four pillars",
            title: "Four bells, one journey.",
            message: "Each bell on the rope opens one part of your learning. Ring them in any order."
        ) {
            GeometryReader { geo in
                let w = geo.size.width
                let xs = (0..<4).map { w * (0.14 + 0.24 * CGFloat($0)) }
                let drops: [CGFloat] = [34, 70, 52, 86]
                ZStack(alignment: .topLeading) {
                    BraidedRopeView(points: { size in
                        // A rope sagging between two hooks.
                        (0...24).map { i in
                            let u = CGFloat(i) / 24
                            return CGPoint(x: u * size.width, y: 18 + 26 * 4 * u * (1 - u))
                        }
                    }, thickness: 9)
                    .frame(width: w, height: 70)

                    ForEach(0..<4, id: \.self) { i in
                        let u = xs[i] / w
                        let ropeY = 18 + 26 * 4 * u * (1 - u)
                        Swaying(degrees: 2.5, period: 5 + Double(i) * 0.6, phase: Double(i)) {
                            VStack(spacing: -4) {
                                BraidedRopeView.vertical(thickness: 6)
                                    .frame(width: 12, height: drops[i])
                                BellImage()
                                    .scaledToFit()
                                    .frame(width: 58, height: 69)
                                Text(pillars[i].title)
                                    .cssFont(15, .semibold)
                                    .foregroundStyle(.white)
                                    .padding(.top, 10)
                            }
                            .frame(width: 90)
                        }
                        .frame(width: 90)
                        .offset(x: xs[i] - 45, y: ropeY)
                        .opacity(shown ? 1 : 0)
                        .offset(y: shown ? 0 : -30)
                        .animation(.timingCurve(0.3, 1.3, 0.5, 1, duration: 0.7).delay(0.15 + Double(i) * 0.12), value: shown)
                    }
                }
            }
            .frame(height: 236)
            .onAppear { shown = true }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Adavus, Mudras, Taal and Theory")
        } extra: {
            VStack(spacing: 0) {
                ForEach(Array(pillars.enumerated()), id: \.offset) { i, pillar in
                    if i > 0 { RowSeparator() }
                    HStack(spacing: 12) {
                        IconBadge(kind: pillar.icon)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(pillar.title).cssFont(17, .semibold).foregroundStyle(.white)
                            Text(pillar.line).font(.system(size: 13)).foregroundStyle(palette.tx2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .frame(minHeight: 56)
                }
            }
            .background(RoundedRectangle(cornerRadius: 18).fill(palette.card))
        }
    }
}

// MARK: - 3. Learn and Practice

struct ModesPage: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        let learn = viewModel.demoMode == .learn
        OnboardingPage(
            eyebrow: learn ? "Learn mode" : "Practice mode",
            title: learn ? "Learn in red and gold." : "Practise in bronze.",
            message: learn
                ? "Learn opens lessons, step-by-step demonstrations and the full video. Tap the switch to try Practice."
                : "Practice goes straight to the camera, so you can record an adavu or hold a mudra right away. Switch any time from the floating button."
        ) {
            VStack(spacing: 22) {
                ZStack {
                    RoundedRectangle(cornerRadius: 32)
                        .fill(Color.clear)
                        .overlay(OrbFill(center: UnitPoint(x: 0.5, y: 0.3), end: 0.88, extent: .closestSide, bronzeInPractice: true))
                        .clipShape(RoundedRectangle(cornerRadius: 32))
                        .overlay(RoundedRectangle(cornerRadius: 32).stroke(palette.line, lineWidth: 1))
                    VStack(spacing: 10) {
                        AppIcon(kind: learn ? .book : .record, size: 44, color: palette.acc, lineWidth: 1.8)
                        Text(learn ? "Watch · Read · Understand" : "Record · Hold · Improve")
                            .cssFont(13, .semibold, tracking: 0.12)
                            .foregroundStyle(palette.acc)
                    }
                }
                .frame(width: 250, height: 190)
                .shadow(color: palette.c1.opacity(0.5), radius: 30)

                ModeToggleButton(mode: viewModel.demoMode) { viewModel.toggleDemoMode() }
                    .accessibilityHint("Previews the other mode")
            }
            .padding(.top, 10)
        }
    }
}

// MARK: - 4. Permissions

struct PermissionsPage: View {
    @Environment(\.palette) private var palette
    let viewModel: OnboardingViewModel

    var body: some View {
        OnboardingPage(
            eyebrow: "Permissions",
            title: "A mirror for your practice.",
            message: "Natyam uses the camera to record adavus and to check your mudras. Adavu recordings stay on this device; mudra practice is never recorded."
        ) {
            ZStack {
                RoundedRectangle(cornerRadius: 28)
                    .fill(RadialGradient(colors: [palette.viewfinderInner, palette.viewfinderOuter],
                                         center: UnitPoint(x: 0.5, y: 0.4), startRadius: 0, endRadius: 130))
                    .overlay(RoundedRectangle(cornerRadius: 28).stroke(palette.line, lineWidth: 1))
                BodyGuideView()
                    .frame(width: 70, height: 140)
                    .opacity(0.6)
                Circle().fill(Color(hex: 0xFF453A)).frame(width: 10, height: 10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(14)
            }
            .frame(width: 150, height: 190)
            .padding(.top, 6)
        } extra: {
            VStack(spacing: 0) {
                permissionRow(.videoCamera, "Camera", "Record adavus and check mudras", state: viewModel.camera,
                              action: viewModel.requestCamera)
                RowSeparator()
                permissionRow(.music, "Microphone", "Capture your footwork in recordings", state: viewModel.microphone,
                              action: viewModel.requestMicrophone)
                RowSeparator()
                permissionRow(.clock, "Notifications", "For your daily practice reminder", state: viewModel.notifications,
                              action: viewModel.requestNotifications)
            }
            .background(RoundedRectangle(cornerRadius: 18).fill(palette.card))

            Text("You can also allow these later, when you first need them.")
                .font(.system(size: 13))
                .foregroundStyle(palette.tx2)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.top, 12)
        }
    }

    private func permissionRow(_ icon: AppIconKind, _ title: String, _ detail: String, state: PermissionState,
                               action: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            IconBadge(kind: icon)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 17)).foregroundStyle(.white)
                Text(detail).font(.system(size: 13)).foregroundStyle(palette.tx2)
            }
            Spacer(minLength: 8)
            switch state {
            case .allowed:
                HStack(spacing: 4) {
                    AppIcon(kind: .tick, size: 14, color: palette.acc, lineWidth: 3)
                    Text("Allowed").cssFont(14, .semibold)
                }
                .foregroundStyle(palette.acc)
            case .denied:
                Text("In Settings").font(.system(size: 14)).foregroundStyle(palette.tx2)
            case .unknown:
                Button(action: action) {
                    Text("Allow")
                        .cssFont(15, .semibold)
                        .foregroundStyle(palette.on)
                        .padding(.horizontal, 16)
                        .frame(height: 34)
                        .background(Capsule().fill(palette.acc))
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel("Allow \(title.lowercased())")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 62)
    }
}

// MARK: - 5. Ready

struct ReadyPage: View {
    @Environment(\.palette) private var palette
    let viewModel: OnboardingViewModel

    @State private var glow = false

    var body: some View {
        OnboardingPage(
            eyebrow: "Your journey begins",
            title: "Namaste, \(viewModel.greetingName).",
            message: "Your dancer is waiting on the Profile. Every lesson, rhythm and recording adds an adornment, until you're ready for your arangetram."
        ) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Color(r: 255, g: 217, b: 140, a: glow ? 0.45 : 0.2), .clear],
                                         center: .center, startRadius: 0, endRadius: 140))
                    .frame(width: 280, height: 280)
                Image("TaalMedallion")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 170, height: 170)
                    .shadow(color: .black.opacity(0.5), radius: 16, y: 14)
                LotusOrnament(color: Color(hex: 0x4A0F0A))
                    .frame(width: 70, height: 52)
            }
            .frame(height: 260)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { glow = true }
            }
        }
    }
}
