//
//  ProfileSheets.swift
//  Natyarambha
//
//  Bottom sheets opened from the Profile: a badge and bookmarks.
//

import SwiftUI

struct AchievementSheet: View {
    @Environment(\.palette) private var palette
    let achievement: Achievement

    var body: some View {
        VStack(spacing: 8) {
            AchievementMedal(achievement: achievement, scale: 1.5)
                .padding(.vertical, 26)
            Text("\(achievement.detail).")
                .font(.system(size: 17))
                .foregroundStyle(palette.tx2)
                .multilineTextAlignment(.center)
            Text(achievement.isEarned ? "Earned" : "\(achievement.value) of \(achievement.target) so far")
                .font(.system(size: 15))
                .foregroundStyle(palette.tx2)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 10)
    }
}

struct BookmarksSheet: View {
    @Environment(\.palette) private var palette
    let rows: [BookmarkRow]
    let onOpen: (String) -> Void

    var body: some View {
        if rows.isEmpty {
            GroupedCard {
                Text("Tap the bookmark on any Theory lesson to keep it here.")
                    .font(.system(size: 15))
                    .foregroundStyle(palette.tx2)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(24)
            }
        } else {
            GroupedCard {
                ForEach(Array(rows.enumerated()), id: \.element.id) { i, row in
                    if i > 0 { RowSeparator() }
                    Button {
                        onOpen(row.id)
                    } label: {
                        IconRow(icon: .bookmark, title: row.name, detail: row.detail)
                    }
                    .buttonStyle(RowPressStyle())
                }
            }
        }
    }
}
