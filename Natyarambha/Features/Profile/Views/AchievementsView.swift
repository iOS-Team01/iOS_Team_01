//
//  AchievementsView.swift
//  Natyarambha
//
//  Achievements (#pac): personal records, earned badges and badges in
//  progress. Badges stay earned even if a streak pauses.
//

import SwiftUI

struct AchievementsView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: ProfileViewModel

    @State private var isScrolled = false

    var body: some View {
        let all = viewModel.achievements
        let earned = all.filter(\.isEarned)
        let pending = all.filter { !$0.isEarned }

        ZStack(alignment: .top) {
            palette.bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    EyebrowText(text: "Profile")
                    BigTitle(text: "Achievements")
                    SubtitleText(text: "\(earned.count) of \(all.count) earned").padding(.top, 4)

                    SectionHeader(text: "Personal records")
                    HStack(spacing: 10) {
                        record(.lamp, "\(viewModel.longestStreak)", "Longest streak")
                        record(.clock, "\(viewModel.bestDayMinutes)", "Best day, min")
                        record(.book, "\(viewModel.lessonsDone)", "Lessons done")
                    }

                    SectionHeader(text: "Earned")
                    if earned.isEmpty {
                        Text("Your first badge is one recording away.")
                            .font(.system(size: 15))
                            .foregroundStyle(palette.tx2)
                            .padding(4)
                    } else {
                        grid(earned)
                    }

                    SectionHeader(text: "In progress")
                    grid(pending)

                    SmallPrint(text: "Badges stay earned, even if a streak pauses.")
                }
                .padding(.horizontal, 16)
                .padding(.top, 66)
                .padding(.bottom, 60)
            }
            .tracksScrolled($isScrolled)

            ScreenNavBar(isScrolled: isScrolled) {
                GlassIconButton(icon: .back, accessibilityLabel: "Back to Profile") { viewModel.back() }
            } trailing: {
                NavBarSpacer()
            }
        }
    }

    private func grid(_ list: [Achievement]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
            ForEach(list) { achievement in
                AchievementBadge(achievement: achievement) { viewModel.showAchievement(achievement) }
            }
        }
        .padding(.top, 4)
    }

    private func record(_ icon: AppIconKind, _ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            AppIcon(kind: icon, size: 24, color: palette.acc).padding(.bottom, 6)
            Text(value)
                .cssFont(26, .light, tracking: -0.02)
                .monospacedDigit()
                .foregroundStyle(.white)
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
}
