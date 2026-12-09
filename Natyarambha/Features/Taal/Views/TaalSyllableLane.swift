//
//  TaalSyllableLane.swift
//  Natyarambha
//
//  The kalam lane under the wheel (#l2 / #l3 / #l4): one box per beat, each
//  holding the words said on it (1, 2 or 4 for the kalams, or the nadai
//  count). The current box and word light up; earlier ones stay brighter.
//

import SwiftUI

struct TaalSyllableLane: View {
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let words: TaalWords
    /// "Madhya" or "Tishra nadai", shown before the instruction.
    let heading: String
    /// Beat and word lit while playing.
    let activeBeat: Int?
    let activeWord: Int?

    @State private var stripWidth: CGFloat = 0

    private var fontSize: CGFloat {
        switch words.wordsPerBeat {
        case 1: 24
        case 2: 20
        case ...4: 17
        default: 15
        }
    }

    private var wordCount: String {
        let names = [1: "one word", 2: "two words", 3: "three words", 4: "four words",
                     5: "five words", 7: "seven words", 9: "nine words"]
        return names[words.wordsPerBeat] ?? "\(words.wordsPerBeat) words"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(heading) · say \(wordCount) on each beat")
                .font(.system(size: 13))
                .foregroundStyle(palette.tx2)
                .frame(maxWidth: .infinity, alignment: .leading)

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(words.beats) { beat in
                            KalamBox(
                                beat: beat,
                                fontSize: fontSize,
                                state: state(of: beat.id),
                                activeWord: beat.id == activeBeat ? activeWord : nil
                            )
                            .id(beat.id)
                        }
                    }
                    .padding(.horizontal, 2)
                    .padding(.top, 4)
                    .padding(.bottom, 6)
                    // Centre the boxes when they all fit.
                    .frame(minWidth: stripWidth)
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { stripWidth = $0 }
                .onChange(of: activeBeat) { _, beat in
                    guard let beat else { return }
                    if reduceMotion {
                        proxy.scrollTo(beat, anchor: .center)
                    } else {
                        withAnimation(.easeInOut(duration: 0.3)) { proxy.scrollTo(beat, anchor: .center) }
                    }
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func state(of index: Int) -> KalamBox.State {
        guard let activeBeat else { return .idle }
        if index == activeBeat { return .active }
        return index < activeBeat ? .done : .idle
    }
}

/// One beat (`.kbox`): its words in a row and the hand action under them.
private struct KalamBox: View {
    enum State { case idle, active, done }

    @Environment(\.palette) private var palette
    let beat: TaalLaneBeat
    let fontSize: CGFloat
    let state: State
    let activeWord: Int?

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 7) {
                ForEach(beat.words.indices, id: \.self) { index in
                    let lit = activeWord == index
                    Text(beat.words[index])
                        .font(.system(size: fontSize, weight: .semibold, design: .serif))
                        .foregroundStyle(wordColor(index))
                        .scaleEffect(lit ? 1.15 : 1)
                        .shadow(color: lit ? palette.acc.opacity(0.55) : .clear, radius: 9)
                        .animation(.easeOut(duration: 0.2), value: lit)
                }
            }
            Text(beat.label)
                .font(.system(size: 12, weight: beat.action == .clap ? .semibold : .regular))
                .foregroundStyle(labelColor)
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.top, 8)
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
        .frame(minWidth: 58, minHeight: 58)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(state == .active ? palette.c1.opacity(0.55) : palette.glass)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(state == .active ? palette.acc : palette.glassLine, lineWidth: 1)
                )
        )
        .animation(.easeOut(duration: 0.2), value: state)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(beat.label): \(beat.words.joined(separator: " "))")
    }

    private func wordColor(_ index: Int) -> Color {
        switch state {
        case .done:
            return .white.opacity(0.85)
        case .active:
            guard let activeWord else { return .white.opacity(0.42) }
            if index == activeWord { return palette.acc }
            return index < activeWord ? .white.opacity(0.85) : .white.opacity(0.42)
        case .idle:
            return .white.opacity(0.42)
        }
    }

    private var labelColor: Color {
        if state == .active { return .white }
        return beat.action == .clap ? palette.acc : palette.tx2
    }
}
