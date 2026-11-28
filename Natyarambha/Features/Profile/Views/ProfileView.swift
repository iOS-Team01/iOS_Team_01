//
//  ProfileView.swift
//  Natyarambha
//
//  Profile (#tpf): the dancer, streak and bells, this week, progress per
//  pillar, achievements, recordings and bookmarks.
//

import SwiftUI

struct ProfileView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: ProfileViewModel

    @State private var isScrolled = false

    var body: some View {
        ZStack(alignment: .top) {
            palette.bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    EyebrowText(text: "You")
                    Text(viewModel.preferences.displayName.isEmpty ? "Profile" : viewModel.preferences.displayName)
                        .cssFont(44, .light, tracking: -0.02)
                        .foregroundStyle(.white)
                    Text("Level \(viewModel.theoryLevel()) · \(viewModel.title.name)\(viewModel.title.gloss.isEmpty ? "" : " (\(viewModel.title.gloss))")")
                        .font(.system(size: 17))
                        .foregroundStyle(palette.tx2)
                        .padding(.top, 4)

                    stage.padding(.top, 18)
                    stats.padding(.top, 12)
                    week.padding(.top, 12)

                    SectionHeader(text: "Your path")
                    path

                    HStack(alignment: .firstTextBaseline) {
                        Text("ACHIEVEMENTS")
                            .cssFont(13, .semibold, tracking: 0.08)
                            .foregroundStyle(.white.opacity(0.7))
                        Spacer()
                        Button("See all") { viewModel.openAchievements() }
                            .font(.system(size: 15))
                            .foregroundStyle(palette.acc)
                            .frame(minHeight: 44)
                    }
                    .padding(.top, 28 - 14)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8 - 14)
                    badges

                    SectionHeader(text: "Your practice")
                    practice

                    SmallPrint(text: "Sample practice history. Real streaks come from your own practice.")
                }
                .padding(.horizontal, 16)
                .padding(.top, 66)
                .padding(.bottom, 60)
            }
            .tracksScrolled($isScrolled)

            ScreenNavBar(isScrolled: isScrolled) {
                GlassIconButton(icon: .back, accessibilityLabel: "Back to Home") { viewModel.back() }
            } trailing: {
                GlassIconButton(icon: .gear, accessibilityLabel: "Settings") { viewModel.openSettings() }
            }
        }
    }

    // MARK: Hero

    private var stage: some View {
        let ready = viewModel.isEveryAdornmentOn
        return Button {
            viewModel.openAdornments()
        } label: {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 32)
                    .fill(RadialGradient(colors: [palette.c1, palette.c2], center: UnitPoint(x: 0.5, y: 0.26),
                                         startRadius: 0, endRadius: 440))

                // Warm light from above; stronger once she is ready.
                Ellipse()
                    .fill(RadialGradient(colors: [Color(r: 255, g: 228, b: 170, a: ready ? 0.5 : 0.22), .clear],
                                         center: .top, startRadius: 0, endRadius: 200))
                    .frame(width: 300, height: 420)
                    .offset(y: -40)

                DancerView(earned: viewModel.worn)
                    .frame(width: 232, height: 319)
                    .padding(.top, 50)

                VStack {
                    HStack(alignment: .top) {
                        DarkChip(text: ready ? "Ready to perform" : "Your dancer")
                            .padding(.top, 2)
                        Spacer()
                        countRing
                    }
                    Spacer()
                    caption(ready: ready)
                }
                .padding(.top, 12)
                .padding(.horizontal, 12)
            }
            .frame(height: 440)
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .overlay(RoundedRectangle(cornerRadius: 32).stroke(palette.line, lineWidth: 1))
            .shadow(color: .black.opacity(0.4), radius: 20, y: 18)
        }
        .buttonStyle(PressScaleStyle(scale: 0.98))
        .accessibilityLabel("Your dancer, \(viewModel.wornCount) of \(AdornmentRules.all.count) adornments. Open adornments.")
    }

    private var countRing: some View {
        let fraction = Double(viewModel.wornCount) / Double(AdornmentRules.all.count)
        return ZStack {
            Circle().stroke(Color.white.opacity(0.16), lineWidth: 3.5)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(palette.acc, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.8), value: fraction)
            VStack(spacing: 2) {
                Text("\(viewModel.wornCount)").cssFont(15, .semibold).foregroundStyle(.white)
                Text("of \(AdornmentRules.all.count)").cssFont(11, .medium).foregroundStyle(palette.tx2)
            }
        }
        .frame(width: 46, height: 46)
        .padding(3)
        .accessibilityHidden(true)
    }

    private func caption(ready: Bool) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(ready ? "Ready for performance" : "Alankaram")
                    .cssFont(20, .semibold)
                    .foregroundStyle(.white)
                Text(viewModel.nextLine)
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            AppIcon(kind: .forward, size: 18, color: .white)
                .frame(width: 36, height: 36)
                .background(GlassBackground(shape: Circle()))
        }
        .padding(.horizontal, 4)
        .padding(.top, 44)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(colors: [.clear, .black.opacity(0.5)], startPoint: .top, endPoint: .bottom)
                .padding(.horizontal, -12)
                .padding(.bottom, -12)
        )
    }

    // MARK: Stats

    private var stats: some View {
        HStack(spacing: 10) {
            statTile(AppIcon(kind: .lamp, size: 24, color: palette.acc), "\(viewModel.streak)", "Day streak")
            statTile(BellImage().scaledToFit().frame(width: 24, height: 24), "\(viewModel.bellCount)", "Bells")
            statTile(AppIcon(kind: .clock, size: 24, color: palette.acc), "\(viewModel.weekMinutes)", "Min this week")
        }
    }

    private func statTile<Icon: View>(_ icon: Icon, _ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            icon.padding(.bottom, 6)
            Text(value)
                .cssFont(26, .light, tracking: -0.02)
                .monospacedDigit()
                .foregroundStyle(.white)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 13))
                .foregroundStyle(palette.tx2)
        }
        .padding(.horizontal, 12)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 20).fill(palette.card))
        .accessibilityElement(children: .combine)
    }

    // MARK: Week

    private var week: some View {
        let practised = viewModel.weekDaysPractised
        let goal = viewModel.preferences.weeklyGoal
        let letters = Array("MTWTFSS")
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("This week").cssFont(17, .semibold).foregroundStyle(.white)
                Spacer()
                Text("Goal · \(goal) days").font(.system(size: 13)).foregroundStyle(palette.tx2)
            }

            HStack(spacing: 4) {
                ForEach(Array(viewModel.weekDays.enumerated()), id: \.element.id) { i, day in
                    let on = viewModel.didPractise(day)
                    VStack(spacing: 6) {
                        Text(String(letters[i]))
                            .font(.system(size: 12))
                            .foregroundStyle(palette.tx2)
                        ZStack {
                            Circle().fill(on ? palette.acc : Color.white.opacity(0.08))
                            if on { AppIcon(kind: .tick, size: 16, color: palette.on, lineWidth: 3) }
                        }
                        .frame(width: 36, height: 36)
                        .overlay {
                            if day.isToday {
                                Circle().stroke(on ? palette.acc : .white, lineWidth: 2)
                                    .padding(on ? -4 : 0)
                                    .overlay { if on { Circle().stroke(palette.bg, lineWidth: 2).padding(-2) } }
                            }
                        }
                        .opacity(day.isFuture ? 0.45 : 1)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide)) + (on ? ", practised" : ""))
                }
            }
            .padding(.top, 14)

            Text(practised >= goal
                 ? "Goal reached this week. Lovely work."
                 : "\(practised) of \(goal) days · \(viewModel.practisedToday ? "today counts" : "a short practice today keeps the lamp lit")")
                .font(.system(size: 13))
                .foregroundStyle(palette.tx2)
                .padding(.top, 12)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22).fill(palette.card))
    }

    // MARK: Path

    private var path: some View {
        GroupedCard {
            ForEach(Array(Pillar.allCases.enumerated()), id: \.element) { i, pillar in
                if i > 0 { RowSeparator().padding(.leading, 66) }
                let p = viewModel.pillars[pillar]
                let count = viewModel.wornCount(in: pillar)
                let total = AdornmentRules.adornments(of: pillar).count
                Button {
                    viewModel.openPillar(pillar)
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().stroke(Color.white.opacity(0.12), lineWidth: 3.5)
                            Circle()
                                .trim(from: 0, to: min(1, p?.fraction ?? 0))
                                .stroke(palette.acc, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            AppIcon(kind: pillar.icon, size: 20, color: palette.acc)
                        }
                        .frame(width: 38, height: 38)
                        .padding(3)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(pillar.title).cssFont(17, .semibold).foregroundStyle(.white)
                            Text("\(p?.done ?? 0) of \(p?.total ?? 0) \(p?.unit ?? "")")
                                .font(.system(size: 13))
                                .foregroundStyle(palette.tx2)
                                .lineSpacing(1)
                        }
                        Spacer(minLength: 0)
                        Text("\(count)/\(total)")
                            .cssFont(15, .semibold)
                            .monospacedDigit()
                            .foregroundStyle(count > 0 ? palette.acc : palette.tx2)
                            .accessibilityLabel("\(count) of \(total) adornments")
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
    }

    // MARK: Badges

    private var badges: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(viewModel.topAchievements) { achievement in
                    AchievementBadge(achievement: achievement) { viewModel.showAchievement(achievement) }
                        .frame(width: 96)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
        }
        .padding(.horizontal, -16)
    }

    // MARK: Practice

    private var practice: some View {
        GroupedCard {
            Button {
                viewModel.showRecordings()
            } label: {
                practiceRow(icon: .attempts, title: "Recordings", count: viewModel.recordingCount)
            }
            .buttonStyle(RowPressStyle())
            RowSeparator()
            Button {
                viewModel.showBookmarks()
            } label: {
                practiceRow(icon: .bookmark, title: "Bookmarked lessons", count: viewModel.bookmarkCount)
            }
            .buttonStyle(RowPressStyle())
        }
    }

    private func practiceRow(icon: AppIconKind, title: String, count: Int) -> some View {
        HStack(spacing: 12) {
            IconBadge(kind: icon)
            Text(title).font(.system(size: 17)).foregroundStyle(.white)
            Spacer(minLength: 0)
            Text("\(count)").cssFont(15, .semibold).monospacedDigit().foregroundStyle(palette.tx2)
            AppIcon(kind: .forward, size: 16, color: .white).opacity(0.5)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

// MARK: - Badge

/// A medallion with name and progress (`.pf-b`).
struct AchievementBadge: View {
    @Environment(\.palette) private var palette
    let achievement: Achievement
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                AchievementMedal(achievement: achievement)
                Text(achievement.name)
                    .cssFont(13, .semibold)
                    .foregroundStyle(achievement.isEarned ? .white : palette.tx2)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                Text(achievement.progressText)
                    .font(.system(size: 11))
                    .foregroundStyle(palette.tx2)
            }
            .padding(.horizontal, 6)
            .padding(.top, 14)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 20).fill(palette.card))
        }
        .buttonStyle(PressScaleStyle(scale: 0.97))
        .accessibilityLabel("\(achievement.name), \(achievement.isEarned ? "earned" : "\(achievement.value) of \(achievement.target)")")
    }
}

/// Gold when earned, otherwise a grey disc inside a progress ring.
struct AchievementMedal: View {
    @Environment(\.palette) private var palette
    let achievement: Achievement
    var scale: CGFloat = 1

    var body: some View {
        ZStack {
            Circle()
                .fill(achievement.isEarned
                      ? AnyShapeStyle(RadialGradient(colors: [Color(hex: 0xFFE2A6), Color(hex: 0xE8BD7E), Color(hex: 0xA8702C)],
                                                     center: UnitPoint(x: 0.36, y: 0.28), startRadius: 0, endRadius: 50))
                      : AnyShapeStyle(Color.white.opacity(0.07)))
                .shadow(color: achievement.isEarned ? palette.acc.opacity(0.35) : .clear, radius: 11)
            if !achievement.isEarned {
                Circle().stroke(Color.white.opacity(0.1), lineWidth: 3).padding(-4)
                Circle()
                    .trim(from: 0, to: min(1, Double(achievement.value) / Double(max(1, achievement.target))))
                    .stroke(palette.acc, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(-4)
            }
            AppIcon(kind: achievement.icon, size: 26, color: achievement.isEarned ? Color(hex: 0x3A1A00) : palette.tx2)
        }
        .frame(width: 60, height: 60)
        .padding(4)
        .scaleEffect(scale)
    }
}
