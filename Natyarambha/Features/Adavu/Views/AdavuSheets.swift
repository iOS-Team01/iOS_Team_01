//
//  AdavuSheets.swift
//  Natyarambha
//

import SwiftUI

/// Sheet explaining adavus (#info).
struct AdavuInfoSheet: View {
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Adavus are the basic units of footwork in Bharatanatyam. Every dance is built from them, so learning them well comes first.")
                .font(.system(size: 17))
                .foregroundStyle(palette.tx2)
                .cssLineHeight(1.35, fontSize: 17)

            GroupedCard {
                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .dot, size: 22, color: palette.acc)
                        Text("Spin the ring to choose an adavu")
                            .font(.system(size: 17))
                            .foregroundStyle(.white)
                    }
                } trailing: {
                    EmptyView()
                }

                RowSeparator()

                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .check, size: 22, color: palette.acc)
                        Text("Tap the centre to open it")
                            .font(.system(size: 17))
                            .foregroundStyle(.white)
                    }
                } trailing: {
                    EmptyView()
                }

                RowSeparator()

                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .square, size: 22, color: palette.acc)
                        Text("Use Practice to record right away")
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

/// Full demonstration video of an adavu (#dv / #watch).
struct AdavuVideoSheet: View {
    var adavuIndex: Int = 0
    var adavuName: String = ""
    /// Bundled clip for the open variation; YouTube plays when there is none.
    var localVideo: URL?
    let onPractice: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            VideoSheetPlayer(
                localVideo: localVideo,
                caption: "A full demonstration with counts and rhythm.",
                accessibilityTitle: "\(adavuName) video"
            )
            Spacer(minLength: 20)
            PrimaryButton("Practice now", action: onPractice)
        }
        .padding(.top, 4)
    }
}

#Preview("Tatta video") {
    AdavuVideoSheet(adavuIndex: 0, adavuName: "Tatta", localVideo: LocalVideoStore.url(forAsset: "Thattadavu1")) {}
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(hex: 0x262223))
        .preferredColorScheme(.dark)
}
