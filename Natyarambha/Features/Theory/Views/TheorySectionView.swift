//
//  TheorySectionView.swift
//  Natyarambha
//
//  A section (#th2): its modules as bells strung along a red rope. Modules
//  unlock one after another; the current bell swings.
//

import SwiftUI

struct TheorySectionView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: TheoryFlowViewModel
    let sectionID: String

    @State private var isScrolled = false

    var body: some View {
        ZStack(alignment: .top) {
            palette.bg.ignoresSafeArea()

            if let section = viewModel.catalog.section(sectionID) {
                ScrollView(showsIndicators: false) {
                    content(section)
                        .padding(.horizontal, 16)
                        .padding(.top, 66)
                        .padding(.bottom, 150)
                }
                .tracksScrolled($isScrolled)
            }

            ScreenNavBar(isScrolled: isScrolled) {
                GlassIconButton(icon: .back, accessibilityLabel: "Back") { viewModel.back() }
            } trailing: {
                NavBarSpacer()
            }
        }
    }

    private func content(_ section: TheorySection) -> some View {
        let n = section.modules.count
        let done = viewModel.doneCount(section)
        let current = viewModel.currentModule(in: section)
        let complete = done == n
        let ids = viewModel.catalog.testQuestions(section: section.id)

        return VStack(alignment: .leading, spacing: 0) {
            TheoryEyebrow(text: "Level \(section.partNumber) · \(section.partName)")
            TheoryTitle(text: section.name)
            SubtitleText(text: "\(done) of \(n) modules done · \(section.minutes) min")
                .padding(.top, 4)

            TheoryHeader(text: "Modules")

            ZStack {
                RopeLine()
                VStack(spacing: 0) {
                    ForEach(section.modules) { module in
                        ModuleNode(
                            module: module,
                            isRight: module.index % 2 == 1,
                            state: viewModel.isDone(module) ? .done : current?.id == module.id ? .current : .locked,
                            unlocked: viewModel.isUnlocked(module)
                        ) {
                            viewModel.openLesson(module)
                        }
                    }
                }
            }
            .padding(.vertical, 6)

            sectionTest(section, complete: complete, questions: ids.count)
                .padding(.top, 20)

            SyllabusFootnote()
        }
    }

    private func sectionTest(_ section: TheorySection, complete: Bool, questions: Int) -> some View {
        Button {
            viewModel.startSectionTest(section)
        } label: {
            HStack(spacing: 14) {
                IconBadge(kind: complete ? .list : .lock, locked: !complete)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Section Test")
                        .cssFont(17, .semibold)
                        .foregroundStyle(.white)
                    Text(complete
                         ? "\(questions) questions · Pass mark \(TheoryCatalog.passMark)%"
                         : "Finish all modules to unlock · \(questions) questions")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.tx2)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(1)
                }
                .opacity(complete ? 1 : 0.6)
                Spacer(minLength: 0)
                if complete { AppIcon(kind: .forward, size: 16, color: .white).opacity(0.5) }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(complete ? palette.line : Color.white.opacity(0.12), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(PressScaleStyle(scale: 0.98))
    }
}

/// The red braided rope down the middle of the module path.
private struct RopeLine: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(LinearGradient(colors: [Color(hex: 0x8C1520), Color(hex: 0xB32A22), Color(hex: 0x8C1520)],
                                 startPoint: .leading, endPoint: .trailing))
            .overlay {
                Canvas { ctx, size in
                    var y: CGFloat = -size.width
                    while y < size.height {
                        var p = Path()
                        p.move(to: CGPoint(x: 0, y: y + size.width))
                        p.addLine(to: CGPoint(x: size.width, y: y))
                        ctx.stroke(p, with: .color(.black.opacity(0.2)), lineWidth: 1)
                        y += 6
                    }
                }
            }
            .frame(width: 8)
            .shadow(color: .black.opacity(0.5), radius: 5, y: 4)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.black.opacity(0.45), lineWidth: 1))
            .frame(maxHeight: .infinity)
    }
}

/// One bell on the rope with its label to the left or right.
private struct ModuleNode: View {
    @Environment(\.palette) private var palette
    let module: TheoryModule
    let isRight: Bool
    let state: ModuleStatusDot.State
    let unlocked: Bool
    let action: () -> Void

    @State private var rung = false

    var body: some View {
        Button {
            rung.toggle()
            action()
        } label: {
            ZStack {
                label
                bell
            }
            .frame(maxWidth: .infinity, minHeight: 104)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(module.name), \(state == .done ? "completed" : state == .current ? "continue here" : "locked"), \(module.minutes) minutes")
        .accessibilityAddTraits(.isButton)
    }

    private var label: some View {
        HStack(spacing: 0) {
            if isRight { Spacer(minLength: 0) }
            VStack(alignment: isRight ? .leading : .trailing, spacing: 2) {
                Text(module.name)
                    .cssFont(17, .semibold)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(isRight ? .leading : .trailing)
                Text("\(module.minutes) min\(state == .current ? " · Continue" : "")")
                    .font(.system(size: 13, weight: state == .current ? .semibold : .regular))
                    .foregroundStyle(state == .current ? palette.acc : palette.tx2)
            }
            .containerRelativeFrame(.horizontal) { w, _ in w / 2 - 46 }
            .opacity(state == .locked ? 0.55 : 1)
            if !isRight { Spacer(minLength: 0) }
        }
    }

    private var bell: some View {
        VStack {
            ZStack(alignment: .bottomTrailing) {
                BellImage()
                    .scaledToFit()
                    .frame(width: 58, height: 58 * 355 / 300)
                    .saturation(state == .locked ? 0 : 1)
                    .brightness(state == .locked ? -0.55 : 0)
                    .shadow(color: state == .current ? palette.acc.opacity(0.65) : .black.opacity(0.55),
                            radius: state == .current ? 16 : 8, y: state == .current ? 0 : 6)
                    .modifier(BellSwing(active: state == .current, rung: rung))

                ZStack {
                    Circle()
                        .fill(state == .done ? palette.acc : palette.bg)
                        .overlay(Circle().stroke(state == .locked ? Color.white.opacity(0.28) : palette.acc, lineWidth: 1.5))
                    AppIcon(
                        kind: state == .done ? .tick : state == .current ? .playTriangleLarge : .lock,
                        size: 14,
                        color: state == .done ? palette.on : state == .locked ? palette.tx2 : palette.acc,
                        lineWidth: 2.8
                    )
                }
                .frame(width: 28, height: 28)
                .offset(x: 8, y: -2)
            }
            .padding(.top, 6)
            Spacer(minLength: 0)
        }
    }
}

/// Bell swing from its top edge: continuous for the current module, a single
/// ring when tapped.
private struct BellSwing: ViewModifier {
    let active: Bool
    let rung: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let reduce = reduceMotion
        return TimelineView(.animation(paused: !active || reduce)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3) / 3
            content.rotationEffect(.degrees(active && !reduce ? Self.angle(t) : 0), anchor: .top)
        }
        .keyframeAnimator(initialValue: 0.0, trigger: rung) { view, angle in
            view.rotationEffect(.degrees(reduce ? 0 : angle), anchor: .top)
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(11, duration: 0.1)
                CubicKeyframe(-8, duration: 0.12)
                CubicKeyframe(4, duration: 0.12)
                CubicKeyframe(0, duration: 0.16)
            }
        }
    }

    /// `@keyframes tsw`: rest, then 11°, -8°, 4° and back over 3 seconds.
    private static func angle(_ t: Double) -> Double {
        let keys: [(Double, Double)] = [(0, 0), (0.2, 11), (0.45, -8), (0.7, 4), (1, 0)]
        for i in 1..<keys.count where t <= keys[i].0 {
            let (t0, a0) = keys[i - 1], (t1, a1) = keys[i]
            let u = (t - t0) / (t1 - t0)
            let eased = u * u * (3 - 2 * u)
            return a0 + (a1 - a0) * eased
        }
        return 0
    }
}
