//
//  SettingsView.swift
//  Natyarambha
//
//  Settings (#pst): weekly goal, reminder, sounds, haptics, privacy note and
//  a two-tap progress reset.
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: ProfileViewModel

    @State private var isScrolled = false

    private var prefs: AppPreferences { viewModel.preferences }

    var body: some View {
        ZStack(alignment: .top) {
            palette.bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    EyebrowText(text: "Profile")
                    BigTitle(text: "Settings")

                    SectionHeader(text: "Practice")
                    GroupedCard {
                        settingRow("Weekly goal", "Days a week you want to practise") { stepper }
                        RowSeparator().padding(.leading, 16)
                        settingRow("Practice reminder", "A gentle nudge, never more than once a day") {
                            Toggle("Practice reminder", isOn: Bindable(prefs).remindersOn)
                                .labelsHidden().tint(palette.acc)
                        }
                        if prefs.remindersOn {
                            RowSeparator().padding(.leading, 16)
                            settingRow("Remind me at", nil) {
                                DatePicker("Remind me at", selection: Bindable(prefs).reminderDate, displayedComponents: .hourAndMinute)
                                    .labelsHidden()
                                    .colorScheme(.dark)
                            }
                        }
                    }

                    SectionHeader(text: "Sound and touch")
                    GroupedCard {
                        settingRow("Bell sounds", nil) {
                            Toggle("Bell sounds", isOn: Bindable(prefs).soundsOn).labelsHidden().tint(palette.acc)
                        }
                        RowSeparator().padding(.leading, 16)
                        settingRow("Haptics", nil) {
                            Toggle("Haptics", isOn: Bindable(prefs).hapticsOn).labelsHidden().tint(palette.acc)
                        }
                    }

                    SectionHeader(text: "Privacy")
                    GroupedCard {
                        HStack(spacing: 12) {
                            IconBadge(kind: .attempts)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Recordings stay on this device").font(.system(size: 17)).foregroundStyle(.white)
                                Text("Camera practice is never uploaded").font(.system(size: 13)).foregroundStyle(palette.tx2)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .frame(minHeight: 52)
                    }

                    SectionHeader(text: "Progress")
                    GroupedCard {
                        Button {
                            viewModel.resetTapped()
                        } label: {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(viewModel.isResetArmed ? "Tap again to reset" : "Reset all progress")
                                    .font(.system(size: 17))
                                    .foregroundStyle(Color(hex: 0xFF6B5E))
                                Text("Bells, adornments, lessons and recordings start again")
                                    .font(.system(size: 13))
                                    .foregroundStyle(palette.tx2)
                                    .multilineTextAlignment(.leading)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(RowPressStyle())
                    }

                    SmallPrint(text: "Natyam prototype")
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

    private func settingRow<Control: View>(_ title: String, _ detail: String?, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 17)).foregroundStyle(.white)
                if let detail {
                    Text(detail).font(.system(size: 13)).foregroundStyle(palette.tx2)
                        .multilineTextAlignment(.leading)
                }
            }
            Spacer(minLength: 8)
            control()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 52)
    }

    private var stepper: some View {
        HStack(spacing: 2) {
            Button { viewModel.changeGoal(by: -1) } label: {
                Text("−").font(.system(size: 20)).foregroundStyle(.white).frame(width: 44, height: 34)
            }
            .accessibilityLabel("Fewer days")
            Text("\(prefs.weeklyGoal)")
                .cssFont(17, .semibold)
                .monospacedDigit()
                .foregroundStyle(.white)
                .frame(minWidth: 22)
            Button { viewModel.changeGoal(by: 1) } label: {
                Text("+").font(.system(size: 20)).foregroundStyle(.white).frame(width: 44, height: 34)
            }
            .accessibilityLabel("More days")
        }
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.1)))
        .accessibilityElement(children: .contain)
    }
}
