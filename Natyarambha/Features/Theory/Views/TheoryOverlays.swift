//
//  TheoryOverlays.swift
//  Natyarambha
//
//  Bottom sheets and alerts shown over the study cover: module completion,
//  the question navigator, and confirmation dialogs.
//

import SwiftUI

/// Dimmed backdrop plus a bottom sheet that can be dragged down to dismiss.
struct StudyBottomSheet<Content: View>: View {
    @Environment(\.palette) private var palette
    let onDismiss: () -> Void
    @ViewBuilder var content: () -> Content

    @State private var drag: CGFloat = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)
                .transition(.opacity)

            VStack(spacing: 14) {
                Capsule().fill(Color.white.opacity(0.35)).frame(width: 38, height: 5).padding(.bottom, 6)
                content()
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 34)
            .frame(maxWidth: .infinity)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                    .fill(Color(hex: 0x232021))
                    .shadow(color: .black.opacity(0.5), radius: 20, y: -10)
                    .ignoresSafeArea(edges: .bottom)
            )
            .offset(y: drag)
            .gesture(
                DragGesture()
                    .onChanged { drag = max(0, $0.translation.height) }
                    .onEnded { value in
                        if value.translation.height > 90 {
                            onDismiss()
                        } else {
                            withAnimation(.easeOut(duration: 0.25)) { drag = 0 }
                        }
                    }
            )
            .transition(.move(edge: .bottom))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Completion

struct TheoryCompletionSheet: View {
    @Environment(\.palette) private var palette
    @Bindable var study: TheoryStudyViewModel

    var body: some View {
        if let module = study.module, let section = study.section {
            let next = study.nextModule
            let isLast = next == nil
            let message = isLast
                ? "You finished every module in \(section.name). The section test is now unlocked."
                : "You finished \(module.name). Nice work."

            StudyBottomSheet(onDismiss: { study.dismissOverlay() }) {
                VStack(spacing: 8) {
                    CompletionCheck()
                        .padding(.vertical, 4)
                    Text(isLast ? "Section complete!" : "Module complete!")
                        .cssFont(28, .bold, tracking: -0.01)
                        .foregroundStyle(.white)
                    Text(message)
                        .font(.system(size: 16))
                        .foregroundStyle(palette.tx2)
                        .multilineTextAlignment(.center)
                        .cssLineHeight(1.4, fontSize: 16)

                    HStack(spacing: 10) {
                        tile("\(module.minutes) min", "Studied")
                        tile("\(study.sectionDoneCount) of \(section.modules.count)", "Modules")
                    }
                    .padding(.top, 10)
                    .padding(.bottom, 6)

                    VStack(spacing: 10) {
                        let buttons = followUps(isLast: isLast, next: next)
                        ForEach(Array(buttons.prefix(2).enumerated()), id: \.offset) { i, item in
                            if i == 0 { PrimaryButton(item.title, action: item.action) }
                            else { SecondaryButton(title: item.title, outlined: true, action: item.action) }
                        }
                    }
                    .padding(.top, 8)

                    Button("Undo") { study.undoComplete() }
                        .cssFont(17, .semibold)
                        .foregroundStyle(palette.acc)
                        .frame(minHeight: 44)
                        .padding(.horizontal, 16)
                }
            }
        }
    }

    private func followUps(isLast: Bool, next: TheoryModule?) -> [(title: String, action: () -> Void)] {
        var list: [(String, () -> Void)] = []
        if isLast && study.isSectionDone { list.append(("Take Section Test", { study.openSectionTest() })) }
        if let next { list.append(("Continue to \(next.name)", { study.continueToNextModule() })) }
        if list.isEmpty { list.append(("Done", { study.forceClose() })) }
        return list
    }

    private func tile(_ value: String, _ label: String) -> some View {
        VStack(spacing: 0) {
            Text(value).cssFont(24, .light).foregroundStyle(.white)
            Text(label).font(.system(size: 12)).foregroundStyle(palette.tx2)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(palette.glass)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(palette.glassLine, lineWidth: 1))
        )
    }
}

/// Gold ring with a tick that draws itself, and two ripples.
struct CompletionCheck: View {
    @Environment(\.palette) private var palette
    @State private var drawn = false
    @State private var rippling = false

    var body: some View {
        ZStack {
            ForEach(0..<2, id: \.self) { i in
                Circle()
                    .stroke(palette.acc, lineWidth: 2)
                    .padding(6)
                    .scaleEffect(rippling ? 1.6 : 1)
                    .opacity(rippling ? 0 : 0.9)
                    .animation(.easeOut(duration: 1.3).delay(0.3 + Double(i) * 0.7).repeatCount(2, autoreverses: false), value: rippling)
            }
            Circle().stroke(palette.acc, lineWidth: 5).padding(4)
            CheckPath()
                .trim(from: 0, to: drawn ? 1 : 0)
                .stroke(palette.acc, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
                .animation(.easeOut(duration: 0.5).delay(0.25), value: drawn)
        }
        .frame(width: 88, height: 88)
        .onAppear {
            drawn = true
            rippling = true
        }
        .accessibilityHidden(true)
    }

    private struct CheckPath: Shape {
        func path(in rect: CGRect) -> Path {
            let s = rect.width / 96
            var p = Path()
            p.move(to: CGPoint(x: 30 * s, y: 49 * s))
            p.addLine(to: CGPoint(x: 43 * s, y: 62 * s))
            p.addLine(to: CGPoint(x: 67 * s, y: 35 * s))
            return p
        }
    }
}

// MARK: - Navigator

struct TheoryNavigatorSheet: View {
    @Environment(\.palette) private var palette
    @Bindable var study: TheoryStudyViewModel

    var body: some View {
        let n = study.ids.count
        StudyBottomSheet(onDismiss: { study.dismissOverlay() }) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Question Navigator")
                            .cssFont(28, .bold)
                            .foregroundStyle(.white)
                        Text("\(study.answeredCount) answered · \(study.markedCount) marked · \(study.unansweredCount) unanswered")
                            .font(.system(size: 15))
                            .foregroundStyle(palette.tx2)
                    }
                    Spacer()
                    GlassIconButton(icon: .close, accessibilityLabel: "Close navigator") { study.dismissOverlay() }
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 10) {
                    ForEach(0..<n, id: \.self) { i in
                        navButton(i)
                    }
                }

                HStack(spacing: 16) {
                    legend(fill: palette.acc, border: palette.acc, "Answered")
                    legend(fill: palette.glass, border: palette.tx2, "Unanswered")
                    legend(fill: Color(hex: 0xFF9F0A), border: Color(hex: 0xFF9F0A), "Marked", round: true)
                }
                .font(.system(size: 13))
                .foregroundStyle(palette.tx2)

                PrimaryButton("Review & Submit") { study.openReview() }
                    .padding(.top, 6)
            }
        }
    }

    private func navButton(_ i: Int) -> some View {
        let answered = study.answers[i] != nil
        let isMarked = study.marked[i]
        let isCurrent = i == study.index && study.screen == .question
        return Button {
            study.jump(to: i)
        } label: {
            Text("\(i + 1)")
                .cssFont(17, .semibold)
                .monospacedDigit()
                .foregroundStyle(answered ? palette.on : .white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(answered ? palette.acc : palette.glass)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(isCurrent ? Color.white : (answered ? palette.acc : palette.glassLine), lineWidth: 1.5)
                        )
                        .shadow(color: isCurrent ? Color.white.opacity(0.18) : .clear, radius: 3)
                )
                .overlay(alignment: .topTrailing) {
                    if isMarked {
                        Circle()
                            .fill(Color(hex: 0xFF9F0A))
                            .overlay(Circle().stroke(palette.bg, lineWidth: 1.5))
                            .frame(width: 8, height: 8)
                            .padding(5)
                    }
                }
        }
        .buttonStyle(PressScaleStyle(scale: 0.94))
        .accessibilityLabel("Question \(i + 1)\(answered ? ", answered" : ", unanswered")\(isMarked ? ", marked" : "")")
    }

    private func legend(fill: Color, border: Color, _ text: String, round: Bool = false) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: round ? 5 : 3)
                .fill(fill)
                .overlay(RoundedRectangle(cornerRadius: round ? 5 : 3).stroke(border, lineWidth: 1))
                .frame(width: 10, height: 10)
            Text(text)
        }
    }
}

// MARK: - Alert

struct TheoryAlertDialog: View {
    @Environment(\.palette) private var palette
    @Bindable var study: TheoryStudyViewModel
    let alert: TheoryStudyViewModel.Alert

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea().transition(.opacity)

            VStack(spacing: 0) {
                VStack(spacing: 6) {
                    Text(title)
                        .cssFont(17, .semibold)
                        .foregroundStyle(.white)
                    Text(message)
                        .font(.system(size: 13))
                        .foregroundStyle(palette.tx2)
                        .multilineTextAlignment(.center)
                        .cssLineHeight(1.4, fontSize: 13)
                }
                .padding(.horizontal, 18)
                .padding(.top, 20)
                .padding(.bottom, 18)

                Rectangle().fill(Color.white.opacity(0.14)).frame(height: 1)
                HStack(spacing: 0) {
                    switch alert {
                    case .leave:
                        alertButton("Leave", color: Color(hex: 0xFF453A)) { study.forceClose() }
                        divider
                        alertButton("Keep Going", bold: true) { study.dismissOverlay() }
                    case .submit:
                        alertButton("Cancel") { study.dismissOverlay() }
                        divider
                        alertButton("Submit", bold: true) { study.finish() }
                    }
                }
            }
            .frame(width: 282)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(r: 48, g: 43, b: 44, a: 0.98))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    .shadow(color: .black.opacity(0.5), radius: 25, y: 20)
            )
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .transition(.scale(scale: 1.08).combined(with: .opacity))
        }
        .accessibilityAddTraits(.isModal)
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.14)).frame(width: 1, height: 48)
    }

    private func alertButton(_ title: String, color: Color? = nil, bold: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: bold ? .semibold : .regular))
                .foregroundStyle(color ?? palette.acc)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
    }

    private var title: String {
        switch alert {
        case .leave: "Leave this test?"
        case .submit: "Submit test?"
        }
    }

    private var message: String {
        switch alert {
        case .leave:
            return "Your answers so far won't be saved."
        case .submit:
            let un = study.unansweredCount
            let mk = study.markedCount
            let first = un > 0 ? "You have \(un) unanswered question\(un > 1 ? "s" : "")" : "You answered every question"
            let second = mk > 0 ? " and \(mk) marked for review" : ""
            return "\(first)\(second). Answers can't be changed after submitting."
        }
    }
}

// MARK: - Info Sheet

/// Sheet explaining the Theory hub (#th1i).
struct TheoryInfoSheet: View {
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SubtitleText(text: "Theory follows the 9-level Gandharva Mahavidyalaya Mandal Bharatanatyam syllabus, from Prarambhik to Alankar Purna.")

            GroupedCard {
                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .book, size: 22, color: palette.acc)
                        Text("Complete modules in order to unlock tests")
                            .font(.system(size: 17))
                            .foregroundStyle(.white)
                    }
                } trailing: {
                    EmptyView()
                }

                RowSeparator()

                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .target, size: 22, color: palette.acc)
                        Text("Choose a level to filter your journey")
                            .font(.system(size: 17))
                            .foregroundStyle(.white)
                    }
                } trailing: {
                    EmptyView()
                }

                RowSeparator()

                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .clock, size: 22, color: palette.acc)
                        Text("Use Test Mode for timed exam practice")
                            .font(.system(size: 17))
                            .foregroundStyle(.white)
                    }
                } trailing: {
                    EmptyView()
                }
            }
        }
        .padding(.top, 4)
    }
}
