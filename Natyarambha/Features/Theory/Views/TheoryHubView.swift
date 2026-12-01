//
//  TheoryHubView.swift
//  Natyarambha
//
//  Theory hub (#th1): search, the level menu, Test Mode and a carousel of
//  parts, each an orbit of its sections around a progress ring.
//

import SwiftUI

struct TheoryHubView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: TheoryFlowViewModel

    @State private var isScrolled = false
    @FocusState private var searchFocused: Bool

    var body: some View {
        ZStack(alignment: .top) {
            palette.bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    TheoryEyebrow(text: "Learn")
                    TheoryTitle(text: "Theory")
                    SubtitleText(text: "Gandharva Mahavidyalaya syllabus, Prarambhik to Alankar Purna")
                        .padding(.top, 4)

                    searchRow
                        .padding(.top, 20)

                    if viewModel.isSearching {
                        searchContent
                    } else {
                        mainContent
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 66)
                .padding(.bottom, 150)
            }
            .scrollDismissesKeyboard(.interactively)
            .tracksScrolled($isScrolled)

            ScreenNavBar(isScrolled: isScrolled) {
                GlassIconButton(icon: .back, accessibilityLabel: "Back to Home") { viewModel.back() }
            } trailing: {
                GlassIconButton(icon: .info, accessibilityLabel: "About Theory") { viewModel.showInfo() }
            }

            if viewModel.isLevelMenuOpen {
                Color.black.opacity(0.001)
                    .ignoresSafeArea()
                    .onTapGesture { viewModel.isLevelMenuOpen = false }
            }
        }
        .onChange(of: searchFocused) { _, focused in
            viewModel.isSearchActive = focused
        }
        .onChange(of: viewModel.isSearchActive) { _, active in
            if !active { searchFocused = false }
        }
    }

    // MARK: Search

    private var searchRow: some View {
        HStack(spacing: 12) {
            SearchField(prompt: "Search theory", text: $viewModel.searchText, isFocused: $searchFocused)
            if viewModel.isSearchActive {
                Button("Cancel") {
                    viewModel.cancelSearch()
                    searchFocused = false
                }
                .font(.system(size: 17))
                .foregroundStyle(palette.acc)
                .frame(minHeight: 44)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.2), value: viewModel.isSearchActive)
    }

    @ViewBuilder
    private var searchContent: some View {
        let query = viewModel.searchText.trimmingCharacters(in: .whitespaces)
        if query.isEmpty {
            suggestions
        } else {
            let results = viewModel.searchResults
            if results.isEmpty {
                TheoryEmptyCard(title: "No results", message: "Nothing in Theory matches “\(query)”.",
                                actionTitle: "Clear search") {
                    viewModel.cancelSearch()
                }
                .padding(.top, 28)
            } else {
                if !results.sections.isEmpty {
                    TheoryHeader(text: "Sections")
                    GroupedCard {
                        ForEach(Array(results.sections.enumerated()), id: \.element.id) { i, section in
                            if i > 0 { RowSeparator() }
                            Button {
                                viewModel.rememberSearch()
                                viewModel.openSection(section.id)
                            } label: {
                                IconRow(icon: AppIconKind(theoryName: section.icon), title: section.name,
                                          detail: "\(section.partName) · \(section.modules.count) modules")
                            }
                            .buttonStyle(RowPressStyle())
                        }
                    }
                }
                if !results.modules.isEmpty {
                    TheoryHeader(text: "Modules")
                    GroupedCard {
                        ForEach(Array(results.modules.enumerated()), id: \.element.id) { i, module in
                            if i > 0 { RowSeparator() }
                            moduleResultRow(module)
                        }
                    }
                }
            }
        }
    }

    private func moduleResultRow(_ module: TheoryModule) -> some View {
        let done = viewModel.isDone(module)
        let unlocked = viewModel.isUnlocked(module)
        let sectionName = viewModel.catalog.section(of: module)?.name ?? ""
        return Button {
            viewModel.rememberSearch()
            viewModel.openLesson(module)
        } label: {
            HStack(spacing: 12) {
                ModuleStatusDot(state: done ? .done : unlocked ? .current : .locked)
                VStack(alignment: .leading, spacing: 1) {
                    Text(module.name).cssFont(17, .semibold).foregroundStyle(.white)
                    Text("\(sectionName) · \(module.minutes) min")
                        .font(.system(size: 13)).foregroundStyle(palette.tx2)
                }
                .opacity(unlocked ? 1 : 0.5)
                Spacer(minLength: 0)
                if unlocked { AppIcon(kind: .forward, size: 16, color: .white).opacity(0.5) }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !viewModel.recentSearches.isEmpty {
                TheoryHeader(text: "Recent searches")
                GroupedCard {
                    ForEach(Array(viewModel.recentSearches.enumerated()), id: \.element) { i, term in
                        if i > 0 { RowSeparator() }
                        suggestionRow(term, icon: .clock)
                    }
                }
            }
            TheoryHeader(text: "Suggestions")
            GroupedCard {
                ForEach(Array(["Sattvika", "Rasa", "Tala", "Kathak", "Devadasi"].enumerated()), id: \.element) { i, term in
                    if i > 0 { RowSeparator() }
                    suggestionRow(term, icon: .spark)
                }
            }
        }
    }

    private func suggestionRow(_ term: String, icon: AppIconKind) -> some View {
        Button {
            viewModel.searchText = term
            searchFocused = true
        } label: {
            HStack(spacing: 12) {
                IconBadge(kind: icon)
                Text(term).font(.system(size: 17)).foregroundStyle(.white)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
    }

    // MARK: Main content

    private var mainContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            levelRow
                .padding(.top, 14)
                .zIndex(2)

            testModeCard
                .padding(.top, 14)

            TheoryHeader(text: "Your journey")
                

            carousel

            if viewModel.visibleParts.count > 1 {
                HStack(spacing: 7) {
                    ForEach(viewModel.catalog.parts.indices, id: \.self) { i in
                        Capsule()
                            .fill(i == viewModel.selectedIndex ? palette.acc : Color.white.opacity(0.28))
                            .frame(width: i == viewModel.selectedIndex ? 22 : 7, height: 7)
                            .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.3), value: viewModel.selectedIndex)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 14)
                .padding(.bottom, 6)
                .accessibilityHidden(true)
            }

            SyllabusFootnote()
        }
    }

    // MARK: Level menu

    private var levelRow: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.2)) {
                    viewModel.isLevelMenuOpen.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Text("\(Text("Level ").foregroundStyle(palette.tx2))\(Text(viewModel.levelName).fontWeight(.semibold).foregroundStyle(palette.acc))")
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
            .accessibilityLabel("Level \(viewModel.levelName)")
            .accessibilityHint("Choose which level Test Mode and the journey follow")

            Text("Test Mode follows this level")
                .font(.system(size: 13))
                .foregroundStyle(palette.tx2)
                .lineSpacing(1)
        }
        .overlay(alignment: .topLeading) {
            if viewModel.isLevelMenuOpen {
                levelMenu
                    .offset(y: 52)
                    .transition(.scale(scale: 0.92, anchor: UnitPoint(x: 0.2, y: 0)).combined(with: .opacity))
            }
        }
    }

    private var levelMenu: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                menuRow("All Levels", selected: viewModel.level == .all) { viewModel.setLevel(.all) }
                Rectangle().fill(Color.white.opacity(0.1)).frame(height: 1).padding(.horizontal, 8).padding(.vertical, 4)
                ForEach(viewModel.catalog.parts) { part in
                    menuRow("\(part.number). \(part.name)", selected: viewModel.level == .part(part.number)) {
                        viewModel.setLevel(.part(part.number))
                    }
                }
            }
            .padding(6)
        }
        .frame(width: 260)
        .frame(maxHeight: 420)
        .fixedSize(horizontal: false, vertical: true)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(r: 48, g: 43, b: 44, a: 0.97))
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(palette.line, lineWidth: 1))
                .shadow(color: .black.opacity(0.55), radius: 20, y: 18)
        )
    }

    private func menuRow(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.system(size: 17))
                    .foregroundStyle(selected ? palette.acc : .white)
                Spacer()
                if selected { AppIcon(kind: .tick, size: 18, color: palette.acc) }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Test Mode

    private var testModeCard: some View {
        Button {
            viewModel.openExam()
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Test Mode")
                        .cssFont(19, .semibold, tracking: -0.01)
                        .foregroundStyle(.white)
                    Text(viewModel.isExamLive
                         ? "Resume your test · \(TheoryFormat.clock(Double(viewModel.exam?.examSecondsLeft ?? 0))) left"
                         : "Learn Bharatanatyam with exam structure")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.78))
                        .multilineTextAlignment(.leading)
                    Text("\(viewModel.levelName) · \(viewModel.examQuestionIDs.count) questions")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(hex: 0xF5D9A6))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color(r: 20, g: 8, b: 0, a: 0.38)))
                        .padding(.top, 6)
                }
                Spacer(minLength: 0)
                AppIcon(kind: .forward, size: 18, color: Color(hex: 0xF5D9A6))
                    .frame(width: 36, height: 36)
                    .background(
                        Circle().fill(Color(r: 20, g: 8, b: 0, a: 0.25))
                            .overlay(Circle().stroke(Color(r: 245, g: 217, b: 166, a: 0.3), lineWidth: 1))
                    )
            }
            .padding(.leading, 16)
            .padding(.trailing, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                BronzeSurface()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(r: 245, g: 217, b: 166, a: 0.28), lineWidth: 1))
                    .shadow(color: .black.opacity(0.4), radius: 17, y: 14)
            )
        }
        .buttonStyle(PressScaleStyle(scale: 0.98))
        .accessibilityLabel("Open Test Mode")
    }

    // MARK: Carousel

    private var carousel: some View {
        let parts = viewModel.visibleParts
        return ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 12) {
                ForEach(parts) { part in
                    TheoryPartCard(
                        part: part,
                        viewModel: viewModel,
                        isSelected: viewModel.selectedIndex == part.number - 1
                    )
                    .id(part.number - 1)
                }
                Color.clear.frame(width: 46)
            }
            .scrollTargetLayout()
            .padding(.horizontal, 16)
            .padding(.vertical, 2)
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: Binding(
            get: { Optional(viewModel.selectedIndex) },
            set: { if let i = $0 { viewModel.selectPart(index: i) } }
        ))
        .padding(.horizontal, -16)
        .frame(height: 412)
    }
}

// MARK: - Part card

/// One level: an orbit of section icons around a progress ring.
struct TheoryPartCard: View {
    @Environment(\.palette) private var palette
    let part: TheoryPart
    let viewModel: TheoryFlowViewModel
    let isSelected: Bool

    var body: some View {
        let total = part.modules.count
        let done = viewModel.doneCount(part)
        let complete = done == total
        let action = complete ? "Review" : done > 0 ? "Continue" : "Start"

        VStack(spacing: 3) {
            orb(done: done, total: total, complete: complete)
                .padding(.top, 28)
                .padding(.bottom, 22)

            Text(part.name)
                .cssFont(26, .semibold, tracking: -0.01)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text("\(part.sections.count) sections · \(total) modules · \(part.minutes) min")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.72))
                .padding(.top, 1)
            Text(part.subtitle)
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.72))
                .opacity(0.85)
                .multilineTextAlignment(.center)
                .lineLimit(2)

            Spacer(minLength: 0)

            HStack {
                Text("\(done) of \(total) done")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.8))
                Spacer()
                Button {
                    if !isSelected { viewModel.selectPart(index: part.number - 1) }
                    viewModel.openPart(part)
                } label: {
                    Text(action)
                        .cssFont(15, .semibold)
                        .foregroundStyle(palette.on)
                        .padding(.horizontal, 18)
                        .frame(height: 38)
                        .background(Capsule().fill(palette.acc))
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel("\(action) \(part.name)")
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 16)
        .frame(width: 296, height: 404)
        .background(
            RoundedRectangle(cornerRadius: 32)
                .fill(RadialGradient(colors: [palette.c1, palette.c2], center: .topLeading, startPoint: 0, endRadius: 400))
                .overlay(RoundedRectangle(cornerRadius: 32).stroke(palette.line, lineWidth: 1))
                .innerShadow(RoundedRectangle(cornerRadius: 32), color: .black.opacity(0.45), blur: 40)
                .shadow(color: .black.opacity(0.4), radius: 15, y: 14)
        )
        .contentShape(RoundedRectangle(cornerRadius: 32))
        .onTapGesture { viewModel.tapPartCard(part) }
        .opacity(isSelected ? 1 : 0.72)
        .scaleEffect(isSelected ? 1 : 0.97)
        .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.35), value: isSelected)
        .accessibilityElement(children: .contain)
    }

    private func orb(done: Int, total: Int, complete: Bool) -> some View {
        let r: CGFloat = 82
        let count = part.sections.count
        return ZStack {
            Circle().fill(Color.black.opacity(0.24)).frame(width: 120, height: 120)
            Circle().stroke(Color.white.opacity(0.14), lineWidth: 4).frame(width: 120, height: 120)
            Circle().stroke(palette.acc.opacity(0.28), style: StrokeStyle(lineWidth: 1, dash: [2, 5])).frame(width: 164, height: 164)
            Circle()
                .trim(from: 0, to: total > 0 ? CGFloat(done) / CGFloat(total) : 0)
                .stroke(palette.acc, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 120, height: 120)
                .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.8), value: done)

            VStack(spacing: 4) {
                if complete {
                    AppIcon(kind: .tick, size: 44, color: palette.acc, lineWidth: 2.4)
                } else {
                    Text("\(part.number)")
                        .cssFont(52, .ultraLight, tracking: -0.02)
                        .foregroundStyle(.white)
                }
                Text("LEVEL")
                    .cssFont(11, .semibold, tracking: 0.1)
                    .foregroundStyle(.white.opacity(0.6))
            }

            ForEach(Array(part.sections.enumerated()), id: \.element.id) { k, section in
                let degrees = -90 + Double(k) * 360 / Double(count) + (count == 2 ? -45 : 0)
                let a = degrees * .pi / 180
                let ok = viewModel.isComplete(section)
                AppIcon(kind: AppIconKind(theoryName: section.icon), size: 17, color: ok ? palette.on : palette.acc)
                    .frame(width: 38, height: 38)
                    .background(
                        Circle()
                            .fill(ok ? palette.acc : Color(hex: 0x2A0907))
                            .overlay(Circle().stroke(ok ? palette.acc : palette.acc.opacity(0.45), lineWidth: 1.5))
                            .shadow(color: .black.opacity(0.45), radius: 5, y: 4)
                    )
                    .offset(x: r * cos(a), y: r * sin(a))
            }
        }
        .frame(width: 200, height: 200)
        .accessibilityHidden(true)
    }
}

private extension RadialGradient {
    /// CSS-style radial gradient anchored at a corner.
    init(colors: [Color], center: UnitPoint, startPoint: CGFloat, endRadius: CGFloat) {
        self.init(colors: colors, center: center, startRadius: startPoint, endRadius: endRadius)
    }
}
