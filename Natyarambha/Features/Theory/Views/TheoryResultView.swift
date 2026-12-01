//
//  TheoryResultView.swift
//  Natyarambha
//
//  Results after a test: score ring, pass badge, and Summary / Insights /
//  Answers tabs.
//

import SwiftUI

struct TheoryResultView: View {
    @Environment(\.palette) private var palette
    @Bindable var study: TheoryStudyViewModel

    private var isExam: Bool { study.kind == .exam }

    var body: some View {
        if let result = study.result {
            let n = study.ids.count

            StudyScaffold {
                GlassIconButton(icon: .close, accessibilityLabel: "Close") { study.forceClose() }
            } center: {
                EmptyView()
            } trailing: {
                StudyTextButton(title: "Done") { study.forceClose() }
            } content: { _ in
                VStack(spacing: 0) {
                    scoreRing(result)
                        .padding(.top, 6)

                    VStack(spacing: 0) {
                        HStack(spacing: 6) {
                            if result.passed { AppIcon(kind: .tick, size: 15, color: Color(hex: 0x30D158), lineWidth: 3) }
                            Text(result.passed ? "Passed" : "Not passed yet")
                                .cssFont(14, .semibold)
                        }
                        .foregroundStyle(result.passed ? Color(hex: 0x30D158) : Color(hex: 0xFF9F0A))
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(Capsule().fill(result.passed ? Color(r: 48, g: 209, b: 88, a: 0.15) : Color(r: 255, g: 159, b: 10, a: 0.15)))
                        .padding(.top, 14)

                        Text(result.passed ? "Well done!" : "Keep practising")
                            .cssFont(28, .bold, tracking: -0.01)
                            .foregroundStyle(.white)
                            .padding(.top, 12)
                        Text("You answered \(result.correct) of \(n) questions correctly.")
                            .font(.system(size: 16))
                            .foregroundStyle(palette.tx2)
                            .padding(.top, 4)
                    }

                    SpeedSegmentedControl(
                        options: tabs.map(\.title),
                        selection: Binding(
                            get: { tabs.firstIndex { $0.tab == study.resultTab } ?? 0 },
                            set: { study.resultTab = tabs[$0].tab; study.openAnswerIndex = nil }
                        ),
                        buttonHeight: 36
                    )
                    .padding(.top, 18)

                    Group {
                        switch study.resultTab {
                        case .summary: summary(result)
                        case .insights: insights(result)
                        case .answers: answers(n: n)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .id(study.screenToken)
                .modifier(StudyEntrance(token: study.screenToken))
            } bar: {
                if isExam {
                    PrimaryButton("Retake Test") { study.retake() }
                } else {
                    HStack(spacing: 12) {
                        SecondaryButton(title: "Retake Test") { study.retake() }
                        if let next = study.nextModuleAfterQuiz {
                            PrimaryButton("Next Module") { study.showLesson(next) }.layoutPriority(1)
                        } else {
                            PrimaryButton("Done") { study.forceClose() }.layoutPriority(1)
                        }
                    }
                }
            }
        }
    }

    private var tabs: [(tab: TheoryStudyViewModel.ResultTab, title: String)] {
        isExam
            ? [(.summary, "Summary"), (.insights, "Insights"), (.answers, "Answers")]
            : [(.summary, "Summary"), (.answers, "Answers")]
    }

    // MARK: Ring

    private func scoreRing(_ result: TheoryResult) -> some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.12), lineWidth: 10)
            Circle()
                .trim(from: 0, to: study.ringRevealed ? CGFloat(result.percent) / 100 : 0)
                .stroke(palette.acc, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 6) {
                Text("\(result.percent)%")
                    .cssFont(54, .ultraLight, tracking: -0.03)
                    .foregroundStyle(.white)
                Text("Score")
                    .cssFont(13, .semibold)
                    .foregroundStyle(palette.acc)
            }
        }
        .frame(width: 166, height: 166)
        .padding(5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Score \(result.percent) percent")
    }

    // MARK: Summary

    private func summary(_ result: TheoryResult) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                StatTile(value: result.correct, label: "Correct", tint: Color(hex: 0x30D158))
                StatTile(value: result.wrong, label: "Incorrect", tint: Color(hex: 0xFF6961))
                StatTile(value: result.skipped, label: "Skipped")
            }
            .padding(.top, 18)

            GroupedCard {
                if isExam {
                    detailRow("Time taken", TheoryFormat.clock(Double(study.elapsedSeconds)))
                    RowSeparator()
                }
                detailRow("Pass mark", "\(TheoryCatalog.passMark)%")
            }
            .padding(.top, 12)

            focusArea(result)
        }
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.system(size: 17)).foregroundStyle(.white)
            Spacer()
            Text(value).font(.system(size: 17)).foregroundStyle(palette.tx2).monospacedDigit()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 52)
    }

    @ViewBuilder
    private func focusArea(_ result: TheoryResult) -> some View {
        if let focus = result.focusGroup {
            let group = study.catalog.groups[focus.group]
            let sectionName = study.catalog.section(group.sectionID)?.name ?? group.name
            TheoryHeader(text: "Focus area")
            GroupedCard {
                Button {
                    study.revise(section: group.sectionID)
                } label: {
                    IconRow(icon: .book, title: "Revise \(sectionName)",
                              detail: "You missed \(focus.missed) of \(focus.total) questions here")
                }
                .buttonStyle(RowPressStyle())
            }
        }
    }

    // MARK: Insights

    private func insights(_ result: TheoryResult) -> some View {
        let answered = study.ids.count - result.skipped
        let average = answered > 0 ? Int((Double(study.elapsedSeconds) / Double(answered)).rounded()) : 0
        return VStack(spacing: 0) {
            HStack(spacing: 10) {
                insightTile("\(result.percent)%", "Accuracy")
                insightTile("\(average)s", "Avg. per question")
            }
            .padding(.top, 18)

            TheoryHeader(text: "By module")
            GroupedCard {
                let rows = study.catalog.groups.indices.compactMap { i in result.groups[i].map { (i, $0) } }
                ForEach(Array(rows.enumerated()), id: \.element.0) { n, row in
                    let (i, score) = row
                    let percent = Int((Double(score.correct) / Double(score.total) * 100).rounded())
                    if n > 0 { Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1) }
                    VStack(spacing: 8) {
                        HStack(spacing: 12) {
                            Text(study.catalog.groups[i].name)
                                .font(.system(size: 15))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text("\(score.correct)/\(score.total) · \(percent)%")
                                .font(.system(size: 15))
                                .monospacedDigit()
                                .foregroundStyle(palette.tx2)
                        }
                        ProgressTrack(
                            fraction: Double(percent) / 100, height: 5,
                            tint: percent >= 70 ? Color(hex: 0x30D158) : percent >= 40 ? Color(hex: 0xFF9F0A) : Color(hex: 0xFF453A)
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }

            focusArea(result)
        }
    }

    private func insightTile(_ value: String, _ label: String) -> some View {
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

    // MARK: Answers

    private enum Outcome { case right, wrong, skipped }

    private func outcome(_ k: Int) -> Outcome {
        guard let a = study.answers[k] else { return .skipped }
        return a == study.questions[k].answer ? .right : .wrong
    }

    private func answers(n: Int) -> some View {
        let all = Array(0..<n)
        let list: [Int]
        switch study.answerFilter {
        case .all: list = all
        case .incorrect: list = all.filter { outcome($0) == .wrong }
        case .skipped: list = all.filter { outcome($0) == .skipped }
        }
        let wrongCount = all.filter { outcome($0) == .wrong }.count
        let skippedCount = all.filter { outcome($0) == .skipped }.count
        let filters: [TheoryStudyViewModel.AnswerFilter] = [.all, .incorrect, .skipped]

        return VStack(spacing: 0) {
            SpeedSegmentedControl(
                options: ["All · \(n)", "Incorrect · \(wrongCount)", "Skipped · \(skippedCount)"],
                selection: Binding(
                    get: { filters.firstIndex(of: study.answerFilter) ?? 0 },
                    set: { study.answerFilter = filters[$0]; study.openAnswerIndex = nil }
                ),
                buttonHeight: 36,
                fontSize: 13
            )
            .padding(.top, 16)

            GroupedCard {
                if list.isEmpty {
                    Text("Nothing here. Nice.")
                        .font(.system(size: 15))
                        .foregroundStyle(palette.tx2)
                        .frame(maxWidth: .infinity)
                        .padding(24)
                } else {
                    ForEach(Array(list.enumerated()), id: \.element) { i, k in
                        if i > 0 { Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1) }
                        answerRow(k)
                    }
                }
            }
            .padding(.top, 12)
        }
    }

    private func answerRow(_ k: Int) -> some View {
        let q = study.questions[k]
        let chosen = study.answers[k]
        let isOpen = study.openAnswerIndex == k
        let result = outcome(k)
        return VStack(spacing: 0) {
            Button {
                withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.3)) {
                    study.openAnswerIndex = isOpen ? nil : k
                }
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(markFill(result))
                        AppIcon(kind: result == .right ? .tick : result == .wrong ? .close : .dash, size: 14,
                                color: markTint(result), lineWidth: 3)
                    }
                    .frame(width: 28, height: 28)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(q.question)
                            .cssFont(16, .medium)
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        Text("Question \(k + 1) · \(q.category)")
                            .font(.system(size: 12))
                            .foregroundStyle(palette.tx2)
                    }
                    Spacer(minLength: 0)
                    AppIcon(kind: .forward, size: 16, color: .white)
                        .opacity(0.55)
                        .rotationEffect(.degrees(isOpen ? 90 : 0))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: 64)
                .contentShape(Rectangle())
            }
            .buttonStyle(RowPressStyle())
            .accessibilityAddTraits(isOpen ? .isSelected : [])

            if isOpen {
                VStack(spacing: 8) {
                    ForEach(Array(q.options.enumerated()), id: \.offset) { i, text in
                        let style: AnswerOption.Style = i == q.answer ? .correct : (i == chosen ? .wrong : .plain)
                        AnswerOption(
                            text: text, style: style,
                            label: i == q.answer ? "Correct answer" : i == chosen ? "Your answer" : nil
                        ) {}
                        .allowsHitTesting(false)
                    }
                    if chosen == nil {
                        explanation("Skipped", "You skipped this question.")
                    }
                    explanation("Explanation", q.explanation)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .transition(.opacity.combined(with: .offset(y: -6)))
            }
        }
    }

    private func explanation(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).cssFont(13, .semibold).foregroundStyle(palette.acc)
            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(palette.tx2)
                .cssLineHeight(1.45, fontSize: 15)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.05)))
    }

    private func markFill(_ o: Outcome) -> Color {
        switch o {
        case .right: Color(r: 48, g: 209, b: 88, a: 0.18)
        case .wrong: Color(r: 255, g: 69, b: 58, a: 0.18)
        case .skipped: Color.white.opacity(0.1)
        }
    }

    private func markTint(_ o: Outcome) -> Color {
        switch o {
        case .right: Color(hex: 0x30D158)
        case .wrong: Color(hex: 0xFF453A)
        case .skipped: palette.tx2
        }
    }
}
