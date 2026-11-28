//
//  TheoryReviewView.swift
//  Natyarambha
//
//  Test Mode's "before you submit" screen: totals, the timer, and the list of
//  questions that are unanswered or marked.
//

import SwiftUI

struct TheoryReviewView: View {
    @Environment(\.palette) private var palette
    @Bindable var study: TheoryStudyViewModel

    var body: some View {
        let n = study.ids.count
        let answered = study.answeredCount
        let marked = study.markedCount
        let attention = (0..<n).filter { study.answers[$0] == nil || study.marked[$0] }
        let showAll = study.reviewFilter == .all
        let rows = showAll ? Array(0..<n) : attention

        StudyScaffold {
            GlassIconButton(icon: .close, accessibilityLabel: "Close") { study.close() }
        } center: {
            Text("Review").cssFont(17, .semibold).foregroundStyle(.white)
        } trailing: {
            NavBarSpacer()
        } content: { _ in
            VStack(alignment: .leading, spacing: 0) {
                TheoryEyebrow(text: "Before you submit")
                TheoryTitle(text: "Review").padding(.top, 2)

                if study.showTimer {
                    TimelineView(.periodic(from: .now, by: 1)) { _ in
                        let left = study.examSecondsLeft
                        GroupedCard {
                            HStack(spacing: 12) {
                                IconBadge(kind: .clock)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Time left \(TheoryFormat.clock(Double(left)))")
                                        .cssFont(17, .semibold)
                                        .monospacedDigit()
                                        .foregroundStyle(left < 60 ? Color(hex: 0xFF6961) : .white)
                                    Text("The test submits automatically at 00:00")
                                        .font(.system(size: 13))
                                        .foregroundStyle(palette.tx2)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .frame(minHeight: 64)
                        }
                    }
                    .padding(.top, 18)
                }

                HStack(spacing: 10) {
                    StatTile(value: answered, label: "Answered", tint: Color(hex: 0x30D158))
                    StatTile(value: marked, label: "Marked", tint: Color(hex: 0xFF9F0A))
                    StatTile(value: n - answered, label: "Unanswered", tint: .white)
                }
                .padding(.top, 12)

                SpeedSegmentedControl(
                    options: ["Needs attention · \(attention.count)", "All · \(n)"],
                    selection: Binding(
                        get: { showAll ? 1 : 0 },
                        set: { study.reviewFilter = $0 == 1 ? .all : .attention }
                    ),
                    buttonHeight: 36
                )
                .padding(.top, 18)

                GroupedCard {
                    if rows.isEmpty {
                        Text("Everything is answered and nothing is marked.")
                            .font(.system(size: 15))
                            .foregroundStyle(palette.tx2)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(24)
                    } else {
                        ForEach(Array(rows.enumerated()), id: \.element) { i, k in
                            if i > 0 { RowSeparator() }
                            reviewRow(k)
                        }
                    }
                }
                .padding(.top, 12)
            }
        } bar: {
            PrimaryButton(action: { study.requestSubmit() }) {
                Text("Submit Test")
                AppIcon(kind: .tick, size: 20, color: palette.primaryText)
            }
            SecondaryButton(title: "Back to Questions", outlined: true) { study.backToQuestions() }
        }
    }

    private func reviewRow(_ k: Int) -> some View {
        let answered = study.answers[k] != nil
        let isMarked = study.marked[k]
        let q = study.questions[k]
        return Button {
            study.jump(to: k)
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(answered ? Color(r: 48, g: 209, b: 88, a: 0.18) : Color.white.opacity(0.1))
                    if answered { AppIcon(kind: .tick, size: 14, color: Color(hex: 0x30D158), lineWidth: 3) }
                }
                .frame(width: 28, height: 28)

                VStack(alignment: .leading, spacing: 1) {
                    Text(q.question)
                        .cssFont(16, .medium)
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text("Question \(k + 1)\(answered ? "" : " · Unanswered")\(isMarked ? " · Marked for review" : "")")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.tx2)
                }
                Spacer(minLength: 0)
                AppIcon(kind: .forward, size: 16, color: .white).opacity(0.5)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
    }
}

/// Big number over a caption (`.t-sc`).
struct StatTile: View {
    @Environment(\.palette) private var palette
    let value: Int
    let label: String
    var tint: Color = .white

    var body: some View {
        VStack(spacing: 0) {
            Text("\(value)")
                .cssFont(30, .light, tracking: -0.02)
                .monospacedDigit()
                .foregroundStyle(tint)
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(palette.tx2)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 18).fill(palette.card))
        .accessibilityElement(children: .combine)
    }
}
