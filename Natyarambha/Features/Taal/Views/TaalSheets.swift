//
//  TaalSheets.swift
//  Natyarambha
//

import SwiftUI

/// About Taalam (#t1i).
struct TaalInfoSheet: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SubtitleText(text: "Taalam is the cycle of beats that holds a dance together. Three ideas shape it.")

            GroupedCard {
                paragraph("Jati", " · how many counts make one laghu: 3, 4, 5, 7 or 9. A laghu is a clap followed by finger counts.")
                divider
                paragraph("Sapta Tala", " · seven families built from laghu, drutam and anudrutam. Each can be set in any of the five jatis, giving 35 talas.")
                divider
                paragraph("Nadai", " · the subdivision inside every beat. Setting a different nadai against a jati is a cross-jati rhythm.")
            }
        }
        .padding(.top, 4)
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)
    }

    private func paragraph(_ lead: String, _ rest: String) -> some View {
        Text("\(Text(lead).fontWeight(.bold))\(rest)")
            .font(.system(size: 17))
            .foregroundStyle(.white)
            .cssLineHeight(1.5, fontSize: 17)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Placeholder demonstration video for a Taal screen.
struct TaalVideoSheet: View {
    @Environment(\.palette) private var palette
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button {
                if let url = URL(string: "https://youtu.be/hrXxqPRtPYk") { openURL(url) }
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(LinearGradient(colors: [.black, palette.c2], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .aspectRatio(16 / 9, contentMode: .fit)
                    Circle()
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 60, height: 60)
                        .overlay(AppIcon(kind: .playTriangle, size: 28, color: .white))
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Play video")

            Text("A demonstration with the hand counts and rhythm. [Open in YouTube](https://youtu.be/hrXxqPRtPYk)")
                .font(.system(size: 17))
                .foregroundStyle(palette.tx2)
                .tint(palette.acc)
        }
        .padding(.top, 4)
    }
}

/// The 35-tala grid (#t3g).
struct TaalGridSheet: View {
    @Environment(\.palette) private var palette
    let selected: TaalSelection
    let onSelect: (_ tala: Int, _ jati: Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SubtitleText(text: "Aksharas in one cycle. Tap any of the 35 to open it.")

            Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                GridRow {
                    Color.clear.frame(width: 70, height: 1)
                    ForEach(TaalCatalog.jatis) { jati in
                        Text(jati.name)
                            .font(.system(size: 11))
                            .foregroundStyle(palette.tx2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .frame(maxWidth: .infinity)
                    }
                }
                ForEach(TaalCatalog.talas.indices, id: \.self) { t in
                    GridRow {
                        Text(TaalCatalog.talas[t].name)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 70, alignment: .leading)
                        ForEach(TaalCatalog.jatis.indices, id: \.self) { j in
                            cell(t, j)
                        }
                    }
                }
            }

            Text("★ Chatushra Triputa is Adi tala")
                .font(.system(size: 13))
                .foregroundStyle(palette.tx2)
        }
        .padding(.top, 4)
    }

    private func cell(_ t: Int, _ j: Int) -> some View {
        let active = t == selected.tala && j == selected.jati
        let count = TaalCatalog.talas[t].counts(jati: TaalCatalog.jatis[j])
        let adi = t == TaalCatalog.adiTala && j == TaalCatalog.adiJati
        return Button {
            onSelect(t, j)
        } label: {
            Text("\(count)\(adi ? " ★" : "")")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(active ? palette.c1 : palette.glass)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(active ? palette.acc : .clear, lineWidth: 1))
                )
        }
        .buttonStyle(PressScaleStyle())
    }
}
