//
//  QuestionsPage.swift
//  Natyarambha
//
//  A few quick questions, each popping up as its own card: name (if we
//  don't have it), experience, focus, practice time, weekly goal, and sound
//  and touch. Answers go straight into the app's preferences.
//

import SwiftUI

struct QuestionsPage: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        let total = viewModel.questions.count
        VStack(spacing: 14) {
            HStack(spacing: 6) {
                ForEach(0..<total, id: \.self) { i in
                    Capsule()
                        .fill(i <= viewModel.questionIndex ? palette.acc : Color.white.opacity(0.16))
                        .frame(height: 4)
                }
            }
            .padding(.horizontal, 24)
            .accessibilityElement()
            .accessibilityLabel("Question \(viewModel.questionIndex + 1) of \(total)")

            ZStack {
                QuestionCard(viewModel: viewModel, question: viewModel.currentQuestion)
                    .id(viewModel.currentQuestion)
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.86).combined(with: .opacity).combined(with: .offset(y: 30)),
                        removal: .scale(scale: 1.06).combined(with: .opacity)
                    ))
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .padding(.top, 8)
    }
}

/// One question in a raised card that pops in.
private struct QuestionCard: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: OnboardingViewModel
    let question: OnboardingQuestion
    @FocusState private var nameFocused: Bool

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    EyebrowText(text: eyebrow)
                    Text(title)
                        .font(.system(size: 28, weight: .semibold))
                        .tracking(-0.3)
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    if let subtitle {
                        SubtitleText(text: subtitle, size: 15)
                    }
                }
                answers
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 28)
                    .fill(palette.card.opacity(0.92))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
                    .overlay(RoundedRectangle(cornerRadius: 28).stroke(palette.line, lineWidth: 1))
                    .shadow(color: .black.opacity(0.45), radius: 30, y: 18)
            )
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onAppear { if question == .name { nameFocused = true } }
    }

    // MARK: Copy

    private var eyebrow: String {
        switch question {
        case .name: "About you"
        case .experience: "Your experience"
        case .focus: "Your focus"
        case .practiceTime: "Your routine"
        case .weeklyGoal: "Your goal"
        case .soundAndTouch: "Sound and touch"
        }
    }

    private var title: String {
        switch question {
        case .name: "What shall we call you?"
        case .experience: "How much Bharatanatyam have you learned?"
        case .focus: "Where would you like to begin?"
        case .practiceTime: "When do you usually practise?"
        case .weeklyGoal: "How many days a week?"
        case .soundAndTouch: "Would you like bells and taps?"
        }
    }

    private var subtitle: String? {
        switch question {
        case .name: "It appears on your Profile."
        case .experience: "We'll open Theory at a level that suits you."
        case .focus: "Choose one or more. You can explore everything anytime."
        case .practiceTime: "We'll send a gentle reminder then."
        case .weeklyGoal: "Your Profile tracks the week against this goal."
        case .soundAndTouch: "You can change these later in Settings."
        }
    }

    // MARK: Answers

    @ViewBuilder
    private var answers: some View {
        let prefs = viewModel.preferences
        switch question {
        case .name:
            TextField("", text: Bindable(prefs).displayName, prompt: Text("Your name").foregroundStyle(palette.tx2))
                .focused($nameFocused)
                .textContentType(.givenName)
                .submitLabel(.next)
                .onSubmit { viewModel.next() }
                .font(.system(size: 20))
                .foregroundStyle(.white)
                .tint(palette.acc)
                .padding(.horizontal, 16)
                .frame(height: 54)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(palette.glass)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(nameFocused ? palette.acc : palette.glassLine, lineWidth: 1))
                )

        case .experience:
            VStack(spacing: 10) {
                ForEach(PracticeExperience.allCases, id: \.self) { option in
                    choice(option.title, detail: option.detail, selected: prefs.experience == option) {
                        viewModel.setExperience(option)
                    }
                }
            }

        case .focus:
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(Pillar.allCases, id: \.self) { pillar in
                    let on = viewModel.isFocused(pillar)
                    Button {
                        viewModel.toggleFocus(pillar)
                    } label: {
                        VStack(spacing: 8) {
                            AppIcon(kind: pillar.icon, size: 28, color: on ? palette.on : palette.acc)
                            Text(pillar.title).cssFont(16, .semibold)
                        }
                        .foregroundStyle(on ? palette.on : .white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 96)
                        .background(
                            RoundedRectangle(cornerRadius: 18)
                                .fill(on ? AnyShapeStyle(palette.acc) : AnyShapeStyle(palette.glass))
                                .overlay(RoundedRectangle(cornerRadius: 18).stroke(on ? .clear : palette.glassLine, lineWidth: 1))
                        )
                    }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }

        case .practiceTime:
            VStack(spacing: 10) {
                ForEach(PracticeTime.allCases, id: \.self) { time in
                    choice(time.title, detail: "Reminder at \(time.timeText)", selected: prefs.practiceTime == time) {
                        viewModel.setPracticeTime(time)
                    }
                }
                HStack {
                    Text("Daily reminder").font(.system(size: 16)).foregroundStyle(.white)
                    Spacer()
                    Toggle("Daily reminder", isOn: Binding(get: { prefs.remindersOn }, set: { viewModel.setReminders($0) }))
                        .labelsHidden()
                        .tint(palette.acc)
                }
                .padding(.horizontal, 4)
                .padding(.top, 4)
            }

        case .weeklyGoal:
            VStack(alignment: .leading, spacing: 12) {
                Text("\(prefs.weeklyGoal) day\(prefs.weeklyGoal == 1 ? "" : "s") a week")
                    .cssFont(20, .semibold)
                    .foregroundStyle(palette.acc)
                    .contentTransition(.numericText())
                // One lamp per day; tap to set the goal.
                HStack(spacing: 6) {
                    ForEach(1...7, id: \.self) { day in
                        let lit = day <= prefs.weeklyGoal
                        Button {
                            withAnimation(.timingCurve(0.3, 1.3, 0.5, 1, duration: 0.35)) { viewModel.setGoal(day) }
                        } label: {
                            AppIcon(kind: .lamp, size: 20, color: lit ? palette.on : palette.tx2)
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(lit ? AnyShapeStyle(palette.acc) : AnyShapeStyle(palette.glass))
                                        .shadow(color: lit ? palette.acc.opacity(0.4) : .clear, radius: 8)
                                )
                        }
                        .buttonStyle(PressScaleStyle())
                        .accessibilityLabel("\(day) day\(day == 1 ? "" : "s") a week")
                        .accessibilityAddTraits(day == prefs.weeklyGoal ? .isSelected : [])
                    }
                }
            }

        case .soundAndTouch:
            VStack(spacing: 0) {
                toggleRow(.music, "Bell sounds", "Ghungroo, chimes and rhythm",
                          isOn: Binding(get: { prefs.soundsOn }, set: { viewModel.setSounds($0) }))
                RowSeparator()
                toggleRow(.hand, "Haptics", "A light tap as you learn",
                          isOn: Binding(get: { prefs.hapticsOn }, set: { viewModel.setHaptics($0) }))
            }
            .background(RoundedRectangle(cornerRadius: 18).fill(palette.glass))
        }
    }

    private func choice(_ title: String, detail: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).cssFont(17, .semibold).foregroundStyle(.white)
                    Text(detail).font(.system(size: 13)).foregroundStyle(palette.tx2)
                }
                Spacer(minLength: 8)
                ZStack {
                    Circle().stroke(selected ? palette.acc : Color.white.opacity(0.3), lineWidth: 2)
                    if selected {
                        Circle().fill(palette.acc)
                        AppIcon(kind: .tick, size: 13, color: palette.on, lineWidth: 3.4)
                    }
                }
                .frame(width: 24, height: 24)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 60)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(selected ? palette.acc.opacity(0.12) : palette.glass)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(selected ? palette.acc : palette.glassLine, lineWidth: selected ? 1.5 : 1))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle(scale: 0.98))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func toggleRow(_ icon: AppIconKind, _ title: String, _ detail: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            IconBadge(kind: icon)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 17)).foregroundStyle(.white)
                Text(detail).font(.system(size: 13)).foregroundStyle(palette.tx2)
            }
            Spacer(minLength: 8)
            Toggle(title, isOn: isOn).labelsHidden().tint(palette.acc)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 60)
    }
}
