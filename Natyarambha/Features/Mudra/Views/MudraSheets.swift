//
//  MudraSheets.swift
//  Natyarambha
//

import SwiftUI

/// Sheet explaining mudras (#m1i).
struct MudraInfoSheet: View {
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SubtitleText(text: "Mudras, or hastas, are expressive hand gestures from the Abhinaya Darpana that convey stories, deities and emotions.")

            GroupedCard {
                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .hand, size: 22, color: palette.acc)
                        Text("Asamyukta · 28 single-hand mudras")
                            .font(.system(size: 17))
                            .foregroundStyle(.white)
                    }
                } trailing: {
                    EmptyView()
                }

                RowSeparator()

                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .spark, size: 22, color: palette.acc)
                        Text("Samyukta · 23 double-hand mudras")
                            .font(.system(size: 17))
                            .foregroundStyle(.white)
                    }
                } trailing: {
                    EmptyView()
                }

                RowSeparator()

                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .videoCamera, size: 22, color: palette.acc)
                        Text("Use Practice to match mudras on camera")
                            .font(.system(size: 17))
                            .foregroundStyle(.white)
                    }
                } trailing: {
                    EmptyView()
                }
            }
        }
        .padding(.top, 4)
    }
}

/// Bottom sheet listing all mudras in the active family (#m2l).
struct MudraListSheet: View {
    @Environment(\.palette) private var palette
    let family: MudraFamily
    let selectedIndex: Int
    var completedIndices: Set<Int> = []
    let onSelect: (Int) -> Void

    var body: some View {
        GroupedCard {
            ForEach(family.mudras.indices, id: \.self) { i in
                let mudra = family.mudras[i]
                let isSelected = i == selectedIndex
                let isCompleted = completedIndices.contains(i)

                Button {
                    onSelect(i)
                } label: {
                    ListRow(minHeight: 52) {
                        HStack(spacing: 12) {
                            ZStack(alignment: .bottomTrailing) {
                                Circle()
                                    .fill(Color.clear)
                                    .overlay(
                                        OrbFill(
                                            center: UnitPoint(x: 0.36, y: 0.26),
                                            end: 0.85,
                                            extent: .closestSide,
                                            bronzeInPractice: true
                                        )
                                    )
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(isSelected ? palette.acc : palette.line, lineWidth: isSelected ? 1.5 : 1))
                                    .frame(width: 44, height: 44)

                                HandGlyphView(
                                    code: mudra.code,
                                    pair: family.isDoubleHand,
                                    color: palette.acc,
                                    lineWidth: 2.2,
                                    height: 32
                                )
                                .frame(width: 44, height: 44)

                                if isCompleted {
                                    Circle()
                                        .fill(palette.acc)
                                        .frame(width: 16, height: 16)
                                        .overlay(Circle().stroke(palette.card, lineWidth: 1.5))
                                        .overlay {
                                            AppIcon(kind: .check, size: 9, color: palette.on, lineWidth: 3)
                                        }
                                        .offset(x: 2, y: 2)
                                }
                            }

                            VStack(alignment: .leading, spacing: 1) {
                                Text(mudra.name)
                                    .font(.system(size: 17, weight: isSelected ? .semibold : .regular))
                                    .foregroundStyle(isSelected ? palette.acc : .white)
                                Text(mudra.meaning)
                                    .font(.system(size: 13))
                                    .foregroundStyle(palette.tx2)
                                    .lineLimit(1)
                            }
                        }
                    } trailing: {
                        Text("\(i + 1)")
                            .font(.system(size: 13))
                            .foregroundStyle(palette.tx2)
                    }
                }
                .buttonStyle(RowPressStyle())

                if i != family.mudras.count - 1 {
                    RowSeparator()
                }
            }
        }
        .padding(.top, 4)
    }
}

/// Bottom sheet listing all viniyogas of a mudra (#m3vv).
struct ViniyogaListSheet: View {
    @Environment(\.palette) private var palette
    let mudra: Mudra
    let familyIndex: Int
    let readIndices: Set<Int>
    let onSelect: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("\(mudra.viniyogas.count) viniyogas. Tap one to watch the video and read the details.")
                .font(.system(size: 17))
                .foregroundStyle(palette.tx2)
                .cssLineHeight(1.35, fontSize: 17)

            GroupedCard {
                ForEach(mudra.viniyogas.indices, id: \.self) { j in
                    let v = mudra.viniyogas[j]
                    let isRead = readIndices.contains(j)

                    Button {
                        onSelect(j)
                    } label: {
                        ListRow(minHeight: 76) {
                            HStack(spacing: 14) {
                                // Thumbnail with read checkmark badge
                                ZStack(alignment: .bottomTrailing) {
                                    Circle()
                                        .fill(Color.clear)
                                        .overlay(
                                            OrbFill(
                                                center: UnitPoint(x: 0.36, y: 0.26),
                                                end: 0.85,
                                                extent: .closestSide,
                                                bronzeInPractice: true
                                            )
                                        )
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(palette.line, lineWidth: 1))
                                        .frame(width: 56, height: 56)

                                    HandGlyphView(
                                        code: mudra.code,
                                        pair: familyIndex == 1,
                                        color: palette.acc,
                                        lineWidth: 2.4,
                                        height: 40
                                    )
                                    .frame(width: 56, height: 56)

                                    if isRead {
                                        Circle()
                                            .fill(palette.acc)
                                            .frame(width: 22, height: 22)
                                            .overlay(Circle().stroke(palette.card, lineWidth: 2))
                                            .overlay {
                                                AppIcon(kind: .check, size: 12, color: palette.on, lineWidth: 3.4)
                                            }
                                            .offset(x: 3, y: 3)
                                    }
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(v.name)
                                        .font(.system(size: 19, weight: .semibold))
                                        .tracking(-0.2)
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Text(v.meaning)
                                        .font(.system(size: 14))
                                        .foregroundStyle(palette.acc.opacity(0.85))
                                        .lineLimit(2)
                                }
                            }
                        } trailing: {
                            RowChevron()
                        }
                    }
                    .buttonStyle(RowPressStyle())

                    if j != mudra.viniyogas.count - 1 {
                        RowSeparator()
                    }
                }
            }
        }
        .padding(.top, 4)
    }
}

/// Sheet showing full reference hand glyph (#mref).
struct MudraReferenceSheet: View {
    @Environment(\.palette) private var palette
    let mudra: Mudra
    let isDoubleHand: Bool

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .stroke(palette.line, lineWidth: 1.5)
                    .frame(width: 224, height: 224)

                Circle()
                    .fill(Color.clear)
                    .overlay(
                        OrbFill(
                            center: UnitPoint(x: 0.36, y: 0.26),
                            end: 0.85,
                            extent: .closestSide,
                            bronzeInPractice: true
                        )
                    )
                    .clipShape(Circle())
                    .overlay(Circle().stroke(palette.acc, lineWidth: 2))
                    .shadow(color: palette.c1.opacity(0.55), radius: 20)
                    .frame(width: 216, height: 216)

                HandGlyphView(
                    code: mudra.code,
                    pair: isDoubleHand,
                    color: palette.acc,
                    lineWidth: 2.6,
                    height: 150
                )
            }
            .padding(.top, 20)

            VStack(spacing: 4) {
                Text(mudra.meaning)
                    .font(.system(size: 17))
                    .foregroundStyle(.white)
                Text("Match this shape with your hand.")
                    .font(.system(size: 15))
                    .foregroundStyle(palette.tx2)
            }
            .multilineTextAlignment(.center)

            Text("Placeholder art")
                .font(.system(size: 12))
                .foregroundStyle(Color.white.opacity(0.4))
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
    }
}
