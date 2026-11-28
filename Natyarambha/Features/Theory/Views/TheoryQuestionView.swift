//
//  TheoryQuestionView.swift
//  Natyarambha
//
//  A question in a quiz or in Test Mode, plus Test Mode's review screen.
//

import SwiftUI

struct TheoryQuestionView: View {
    @Environment(\.palette) private var palette
    @Bindable var study: TheoryStudyViewModel

    private var isExam: Bool { study.kind == .exam }

    var body: some View {
        if let q = study.currentQuestion {
            let k = study.index
            let n = study.ids.count
            let answer = study.answers.indices.contains(k) ? study.answers[k] : nil
            let isChecked = !isExam && study.checked.indices.contains(k) && study.checked[k]

            StudyScaffold {
                GlassIconButton(icon: .close, accessibilityLabel: "Close") { study.close() }
            } center: {
                if isExam {
                    if study.showTimer { ExamClockPill(study: study) }
                } else {
                    Text(study.title)
                        .cssFont(17, .semibold)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
            } trailing: {
                if isExam {
                    GlassIconButton(icon: .grid, accessibilityLabel: "Question navigator") { study.showNavigator() }
                } else {
                    NavBarSpacer()
                }
            } content: { _ in
                VStack(alignment: .leading, spacing: 0) {
                    progressHeader(n: n)

                    HStack {
                        Text("Question \(k + 1) of \(n)")
                            .font(.system(size: 13))
                            .foregroundStyle(palette.tx2)
                        Spacer()
                        if isExam {
                            Button(study.isLastQuestion ? "Skip to review" : "Skip") { study.advanceExam() }
                                .cssFont(15, .semibold)
                                .foregroundStyle(palette.acc)
                                .frame(minWidth: 44, minHeight: 44)
                        }
                    }
                    .frame(minHeight: 24)
                    .padding(.top, 10)

                    DarkChip(text: q.category)
                        .padding(.top, 6)

                    Text(q.question)
                        .cssFont(26, .semibold, tracking: -0.015)
                        .foregroundStyle(.white)
                        .cssLineHeight(1.2, fontSize: 26)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 10)
                        .padding(.bottom, 6)
                        .accessibilityAddTraits(.isHeader)

                    Text("Select one answer")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.tx2)
                        .padding(.bottom, 14)

                    VStack(spacing: 10) {
                        ForEach(Array(q.options.enumerated()), id: \.offset) { i, text in
                            AnswerOption(
                                text: text,
                                style: style(of: i, correct: q.answer, chosen: answer, checked: isChecked),
                                label: label(of: i, correct: q.answer, chosen: answer, checked: isChecked)
                            ) { study.pick(i) }
                        }
                    }
                    .accessibilityElement(children: .contain)

                    if isExam {
                        markButton(isMarked: study.marked.indices.contains(k) && study.marked[k])
                    }

                    if isChecked {
                        feedback(correct: answer == q.answer, text: q.explanation)
                    }
                }
                .id(study.screenToken)
                .modifier(StudyEntrance(token: study.screenToken))
            } bar: {
                bar(answer: answer, isChecked: isChecked)
            }
        }
    }

    // MARK: Pieces

    @ViewBuilder
    private func progressHeader(n: Int) -> some View {
        if isExam {
            ProgressTrack(fraction: Double(study.answeredCount) / Double(max(1, n)), height: 4)
                .padding(.top, 8)
        } else {
            HStack(spacing: 4) {
                ForEach(0..<n, id: \.self) { i in
                    Capsule()
                        .fill(i < study.index ? palette.acc : i == study.index ? Color.white : Color.white.opacity(0.14))
                        .frame(height: 4)
                }
            }
            .padding(.top, 8)
            .accessibilityHidden(true)
        }
    }

    private func style(of i: Int, correct: Int, chosen: Int?, checked: Bool) -> AnswerOption.Style {
        if checked {
            if i == correct { return .correct }
            if i == chosen { return .wrong }
            return .dimmed
        }
        return chosen == i ? .selected : .plain
    }

    private func label(of i: Int, correct: Int, chosen: Int?, checked: Bool) -> String? {
        guard checked else { return nil }
        if i == correct { return "Correct answer" }
        if i == chosen { return "Your answer" }
        return nil
    }

    private func markButton(isMarked: Bool) -> some View {
        Button {
            study.toggleMark()
        } label: {
            HStack(spacing: 8) {
                AppIcon(kind: .flag, size: 18, color: isMarked ? Color(hex: 0xFF9F0A) : palette.tx2)
                Text(isMarked ? "Marked for review" : "Mark for review")
                    .cssFont(15, .semibold)
            }
            .foregroundStyle(isMarked ? Color(hex: 0xFF9F0A) : palette.tx2)
            .padding(.horizontal, 18)
            .frame(minHeight: 44)
            .background(
                Capsule()
                    .fill(isMarked ? Color(r: 255, g: 159, b: 10, a: 0.12) : palette.glass)
                    .overlay(Capsule().stroke(isMarked ? Color(r: 255, g: 159, b: 10, a: 0.5) : palette.glassLine, lineWidth: 1))
            )
        }
        .buttonStyle(PressScaleStyle())
        .frame(maxWidth: .infinity)
        .padding(.top, 16)
        .accessibilityAddTraits(isMarked ? .isSelected : [])
    }

    private func feedback(correct: Bool, text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(correct ? "Correct" : "Not quite")
                .cssFont(13, .semibold)
                .foregroundStyle(palette.acc)
            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(palette.tx2)
                .cssLineHeight(1.45, fontSize: 15)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(palette.card))
        .padding(.top, 14)
        .transition(.opacity.combined(with: .offset(y: 8)))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func bar(answer: Int?, isChecked: Bool) -> some View {
        if isExam {
            HStack(spacing: 12) {
                Button {
                    study.previousQuestion()
                } label: {
                    HStack(spacing: 4) {
                        AppIcon(kind: .back, size: 18, color: .white)
                        Text("Previous")
                    }
                    .cssFont(17, .semibold)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Capsule().fill(Color.white.opacity(0.14)))
                }
                .buttonStyle(PressScaleStyle())
                .opacity(study.index == 0 ? 0.35 : 1)
                .allowsHitTesting(study.index > 0)
                .frame(maxWidth: .infinity)

                PrimaryButton(action: { study.advanceExam() }) {
                    Text(study.isLastQuestion ? "Review & Submit" : "Next")
                    if !study.isLastQuestion { AppIcon(kind: .forward, size: 18, color: palette.primaryText) }
                }
                .frame(maxWidth: .infinity)
                .layoutPriority(1)
            }
        } else if isChecked {
            PrimaryButton(action: { study.nextQuestion() }) {
                Text(study.isLastQuestion ? "See Results" : "Next Question")
                AppIcon(kind: .forward, size: 18, color: palette.primaryText)
            }
        } else {
            PrimaryButton("Submit Answer") { study.submitAnswer() }
                .opacity(answer == nil ? 0.35 : 1)
                .allowsHitTesting(answer != nil)
        }
    }
}

/// Countdown pill shown in the exam's nav bar; turns red under a minute.
struct ExamClockPill: View {
    @Environment(\.palette) private var palette
    let study: TheoryStudyViewModel

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let left = study.examSecondsLeft
            HStack(spacing: 6) {
                AppIcon(kind: .clock, size: 18, color: left < 60 ? Color(hex: 0xFF6961) : .white)
                Text(TheoryFormat.clock(Double(left)))
                    .cssFont(15, .semibold)
                    .monospacedDigit()
                    .foregroundStyle(left < 60 ? Color(hex: 0xFF6961) : .white)
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(GlassBackground(shape: Capsule()))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Time left")
            .accessibilityValue(TheoryFormat.clock(Double(left)))
        }
    }
}

/// A selectable answer (`.t-o`).
struct AnswerOption: View {
    enum Style { case plain, selected, correct, wrong, dimmed }

    @Environment(\.palette) private var palette
    let text: String
    let style: Style
    let label: String?
    let action: () -> Void

    private var tint: Color {
        switch style {
        case .correct: Color(hex: 0x30D158)
        case .wrong: Color(hex: 0xFF453A)
        default: palette.acc
        }
    }

    private var showsMark: Bool { style == .selected || style == .correct || style == .wrong }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(showsMark ? tint : Color.white.opacity(0.3), lineWidth: 2)
                    if showsMark {
                        Circle().fill(tint)
                        AppIcon(kind: style == .wrong ? .close : .tick, size: 13,
                                color: style == .correct ? Color(hex: 0x04210D) : style == .wrong ? .white : palette.on,
                                lineWidth: 3.4)
                    }
                }
                .frame(width: 24, height: 24)

                Text(text)
                    .font(.system(size: 17))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .cssLineHeight(1.25, fontSize: 17)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let label {
                    Text(label)
                        .cssFont(12, .semibold)
                        .foregroundStyle(style == .correct ? Color(hex: 0x30D158) : Color(hex: 0xFF6961))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(fill)
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(showsMark ? tint : .clear, lineWidth: 1.5))
            )
            .opacity(style == .dimmed ? 0.45 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(PressScaleStyle(scale: 0.98))
        .animation(.easeOut(duration: 0.2), value: style)
        .accessibilityLabel(text)
        .accessibilityValue(label ?? "")
        .accessibilityAddTraits(style == .selected ? .isSelected : [])
    }

    private var fill: Color {
        switch style {
        case .selected: palette.acc.opacity(0.11)
        case .correct: Color(r: 48, g: 209, b: 88, a: 0.12)
        case .wrong: Color(r: 255, g: 69, b: 58, a: 0.12)
        default: palette.card
        }
    }
}
