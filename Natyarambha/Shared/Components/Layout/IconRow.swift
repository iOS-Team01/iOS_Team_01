//
//  IconRow.swift
//  Natyarambha
//

import SwiftUI

/// Tall list row: icon badge, title, detail, optional count and chevron.
struct IconRow: View {
    @Environment(\.palette) private var palette
    let icon: AppIconKind
    var locked = false
    let title: String
    let detail: String
    var count: String?
    var countOn = false
    var showsChevron = true
    var titleSize: CGFloat = 17

    var body: some View {
        HStack(spacing: 12) {
            IconBadge(kind: icon, locked: locked)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .cssFont(titleSize, .semibold)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(palette.tx2)
                    .multilineTextAlignment(.leading)
            }
            .opacity(locked ? 0.5 : 1)
            Spacer(minLength: 0)
            if let count {
                Text(count)
                    .cssFont(15, .semibold)
                    .monospacedDigit()
                    .foregroundStyle(countOn ? palette.acc : palette.tx2)
            }
            if showsChevron && !locked {
                AppIcon(kind: .forward, size: 16, color: .white).opacity(0.5)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 64)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
