//
//  TaalSyllableLane.swift
//  Natyarambha
//
//  The lane of solkattu syllables under the wheel (#l2 / #l3 / #l4). The
//  current syllable fills with gold over one bowl interval; earlier ones stay
//  gold.
//

import SwiftUI

struct TaalSyllableLane: View {
    let pattern: TaalPattern
    let activeIndex: Int?
    /// Seconds one syllable takes to fill.
    let interval: Double

    private var fontSize: CGFloat {
        switch pattern.syllables.count {
        case ...6: 34
        case ...9: 28
        case ...16: 23
        case ...24: 19
        case ...36: 17
        default: 15
        }
    }

    var body: some View {
        // Syllable index at which each group starts.
        let starts = pattern.groupWidths.reduce(into: [0]) { $0.append($0.last! + $1) }
        FlowLayout(horizontalSpacing: 20, verticalSpacing: 2) {
            ForEach(pattern.groupWidths.indices, id: \.self) { group in
                HStack(spacing: 7) {
                    ForEach(0..<pattern.groupWidths[group], id: \.self) { offset in
                        let index = starts[group] + offset
                        if pattern.syllables.indices.contains(index) {
                            SyllableCell(
                                text: pattern.syllables[index],
                                size: fontSize,
                                state: state(of: index),
                                interval: interval
                            )
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
    }

    private func state(of index: Int) -> SyllableCell.State {
        guard let activeIndex else { return .idle }
        if index == activeIndex { return .active }
        return index < activeIndex ? .done : .idle
    }
}

private struct SyllableCell: View {
    enum State { case idle, active, done }

    @Environment(\.palette) private var palette
    let text: String
    let size: CGFloat
    let state: State
    let interval: Double

    @SwiftUI.State private var fill: CGFloat = 0

    var body: some View {
        let font = Font.system(size: size, weight: .semibold, design: .serif)
        Text(text)
            .font(font)
            .foregroundStyle(.white.opacity(0.4))
            .lineSpacing(0)
            .padding(.vertical, size * 0.25)
            .overlay(alignment: .leading) {
                Text(text)
                    .font(font)
                    .foregroundStyle(palette.acc)
                    .fixedSize()
                    .mask(alignment: .leading) {
                        GeometryReader { geo in
                            Rectangle().frame(width: geo.size.width * (state == .done ? 1 : fill))
                        }
                    }
            }
            .scaleEffect(state == .active ? 1.2 : 1)
            .shadow(color: state == .active ? palette.acc.opacity(0.55) : .clear, radius: 9)
            .animation(.easeOut(duration: 0.12), value: state)
            .onChange(of: state) { _, newValue in
                if newValue == .active {
                    fill = 0
                    withAnimation(.linear(duration: max(0.05, interval))) { fill = 1 }
                } else {
                    fill = 0
                }
            }
            .accessibilityLabel(text)
    }
}
