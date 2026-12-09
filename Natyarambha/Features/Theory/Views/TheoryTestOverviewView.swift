//
//  TheoryTestOverviewView.swift
//  Natyarambha
//
//  The screen before a test begins: a short brief for module, section and
//  level quizzes, and the longer Test Mode brief with timer options.
//

import SwiftUI

struct TheoryTestOverviewView: View {
    @Environment(\.palette) private var palette
    @Bindable var study: TheoryStudyViewModel

    var body: some View {
        StudyScaffold {
            GlassIconButton(icon: .close, accessibilityLabel: "Close") { study.close() }
        } center: {
            EmptyView()
        } trailing: {
            NavBarSpacer()
        } content: { _ in
            if study.kind == .exam { examBody } else { quizBody }
        } bar: {
            PrimaryButton(action: { study.beginTest() }) {
                Text(study.kind == .exam ? "Begin Test" : "Begin Test")
                if study.kind == .exam {
                    AppIcon(kind: .forward, size: 18, color: palette.primaryText)
                }
            }
        }
    }

    // MARK: Quiz

    private var quizBody: some View {
        VStack(spacing: 0) {
            AppIcon(kind: .book, size: 40, color: palette.acc, lineWidth: 1.6)
                .frame(width: 100, height: 100)
                .background(medallion)
                .padding(.top, 4)

            VStack(spacing: 4) {
                TheoryEyebrow(text: study.eyebrow)
                Text(study.title)
                    .cssFont(40, .light, tracking: -0.02)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(study.ids.count) questions")
                    .font(.system(size: 17))
                    .foregroundStyle(palette.tx2)
                    .padding(.top, 2)
            }
            .padding(.top, 18)

            TheoryHeader(text: "Before you begin").frame(maxWidth: .infinity, alignment: .leading)
            GroupedCard {
                infoRow(.check, "One correct answer per question")
                RowSeparator()
                infoRow(.target, "Score \(TheoryCatalog.passMark)% or more to pass")
                RowSeparator()
                infoRow(.clock, "No timer. Retake as many times as you like")
                RowSeparator()
                infoRow(.list, "An explanation appears after each answer")
            }
            SmallPrint(text: "Practice questions based on the syllabus.")
        }
    }

    private var medallion: some View {
        Circle()
            .fill(RadialGradient(colors: [palette.c1, palette.c2], center: UnitPoint(x: 0.36, y: 0.26), startRadius: 0, endRadius: 90))
            .overlay(Circle().stroke(palette.acc, lineWidth: 1.5))
            .shadow(color: palette.c1.opacity(0.55), radius: 20)
    }

    // MARK: Exam

    private var examBody: some View {
        let n = study.ids.count
        let minutes = study.totalSeconds / 60
        let groups = uniqueGroups()

        return VStack(alignment: .leading, spacing: 0) {
            TheoryEyebrow(text: "Test Mode · \(study.levelName)")
            TheoryTitle(text: "\(study.levelName) Test", size: study.levelName.count > 14 ? 34 : 44)
                .padding(.top, 2)
            SubtitleText(text: "\(n) questions · \(minutes) minutes")
                .padding(.top, 4)

            levelRow
                .padding(.top, 16)
                .zIndex(2)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                factTile(.clock, "Duration", "\(minutes) Minutes")
                factTile(.list, "Questions", "\(n) Questions")
                factTile(.grid, "Format", "MCQ")
                factTile(.check, "Pass mark", "\(TheoryCatalog.passMark)% to pass")
            }
            .padding(.top, 22)

            TheoryHeader(text: "Test syllabus")
            GroupedCard {
                ForEach(Array(groups.enumerated()), id: \.element) { i, g in
                    if i > 0 { RowSeparator() }
                    HStack(spacing: 12) {
                        Text("\(i + 1)")
                            .cssFont(13, .semibold)
                            .foregroundStyle(palette.tx2)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(palette.glassLine))
                        VStack(alignment: .leading, spacing: 0) {
                            Text(study.catalog.groups[g].name)
                                .font(.system(size: 16))
                                .foregroundStyle(.white)
                            Text(study.catalog.section(study.catalog.groups[g].sectionID)?.partName ?? "")
                                .font(.system(size: 13))
                                .foregroundStyle(palette.tx2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .frame(minHeight: 52)
                }
            }

            TheoryHeader(text: "Before you begin")
            GroupedCard {
                infoRow(.check, "One correct answer per question")
                RowSeparator()
                infoRow(.flag, "Skip or mark questions for review, then return to them")
                RowSeparator()
                infoRow(.clock, "The timer keeps running if you leave the test")
                RowSeparator()
                infoRow(.list, "Answers and explanations unlock after you submit")
            }

            TheoryHeader(text: "Options")
            GroupedCard {
                switchRow("Show timer", "Shows the countdown. The test still ends when time runs out.", isOn: $study.showTimer)
                RowSeparator()
                switchRow("Haptic feedback", "A light tap when you choose an answer.", isOn: $study.hapticsOn)
            }

            SmallPrint(text: "Practice questions based on the syllabus.")
        }
        .background {
            // Tapping anywhere else closes the level menu.
            if study.isLevelMenuOpen {
                Color.black.opacity(0.001)
                    .onTapGesture { withAnimation(.easeOut(duration: 0.2)) { study.isLevelMenuOpen = false } }
            }
        }
    }

    // MARK: Level menu

    /// `.t-lvr`: the level pill and its menu; questions come from this level.
    private var levelRow: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.2)) {
                    study.isLevelMenuOpen.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Text("\(Text("Level ").foregroundStyle(palette.tx2))\(Text(study.levelName).fontWeight(.semibold).foregroundStyle(palette.acc))")
                        .font(.system(size: 15))
                    AppIcon(kind: .scroll, size: 16, color: palette.tx2)
                }
                .padding(.leading, 14)
                .padding(.trailing, 10)
                .frame(height: 44)
                .background(
                    Capsule()
                        .fill(palette.glass)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(palette.glassLine, lineWidth: 1))
                )
            }
            .buttonStyle(PressScaleStyle())
            .accessibilityLabel("Test level, \(study.levelName). Change level")

            Text("Questions come from this level")
                .font(.system(size: 13))
                .foregroundStyle(palette.tx2)
                .lineSpacing(1)
        }
        .overlay(alignment: .topLeading) {
            if study.isLevelMenuOpen {
                levelMenu
                    .offset(y: 52)
                    .transition(.scale(scale: 0.92, anchor: UnitPoint(x: 0.2, y: 0)).combined(with: .opacity))
            }
        }
    }

    private var levelMenu: some View {
        let levels = study.examLevels
        return ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                ForEach(levels) { level in
                    menuRow(level)
                    if level.id == 0 {
                        Rectangle().fill(Color.white.opacity(0.1)).frame(height: 1).padding(.horizontal, 8).padding(.vertical, 4)
                    }
                }
            }
            .padding(6)
        }
        .frame(width: 272)
        .frame(maxHeight: 380)
        .fixedSize(horizontal: false, vertical: true)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(r: 48, g: 43, b: 44, a: 0.97))
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(palette.line, lineWidth: 1))
                .shadow(color: .black.opacity(0.55), radius: 20, y: 18)
        )
    }

    private func menuRow(_ level: TheoryExamLevel) -> some View {
        let selected = level.id == study.examLevelID
        return Button {
            withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.2)) {
                study.selectExamLevel(level)
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text(level.title)
                        .font(.system(size: 17))
                        .foregroundStyle(selected ? palette.acc : .white)
                    Text("\(level.questionCount) questions")
                        .font(.system(size: 12))
                        .foregroundStyle(palette.tx2)
                }
                .multilineTextAlignment(.leading)
                Spacer()
                if selected { AppIcon(kind: .tick, size: 18, color: palette.acc) }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// Question groups in the order they first appear.
    private func uniqueGroups() -> [Int] {
        var seen = Set<Int>()
        return study.questions.map(\.group).filter { seen.insert($0).inserted }
    }

    private func factTile(_ icon: AppIconKind, _ label: String, _ value: String) -> some View {
        HStack(spacing: 10) {
            IconBadge(kind: icon)
            VStack(alignment: .leading, spacing: 0) {
                Text(label)
                    .cssFont(11, .semibold)
                    .foregroundStyle(palette.tx2)
                Text(value)
                    .cssFont(17, .semibold)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 18).fill(palette.card))
    }

    private func infoRow(_ icon: AppIconKind, _ text: String) -> some View {
        HStack(spacing: 12) {
            IconBadge(kind: icon)
            Text(text)
                .font(.system(size: 16))
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 56)
    }

    private func switchRow(_ title: String, _ detail: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 17)).foregroundStyle(.white)
                Text(detail).font(.system(size: 13)).foregroundStyle(palette.tx2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 8)
            Toggle(title, isOn: isOn)
                .labelsHidden()
                .tint(palette.acc)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 52)
    }
}
