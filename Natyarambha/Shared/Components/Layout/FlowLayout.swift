//
//  FlowLayout.swift
//  Natyarambha
//
//  Wrapping, centre-justified rows (CSS `display:flex; flex-wrap:wrap;
//  justify-content:center`).
//

import SwiftUI

struct FlowLayout: Layout {
    var horizontalSpacing: CGFloat = 8
    var verticalSpacing: CGFloat = 8

    private func rows(for subviews: Subviews, maxWidth: CGFloat) -> [[Int]] {
        var rows: [[Int]] = [[]]
        var width: CGFloat = 0
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = rows[rows.count - 1].isEmpty ? size.width : horizontalSpacing + size.width
            if width + needed > maxWidth, !rows[rows.count - 1].isEmpty {
                rows.append([index])
                width = size.width
            } else {
                rows[rows.count - 1].append(index)
                width += needed
            }
        }
        return rows
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let rows = rows(for: subviews, maxWidth: maxWidth)
        var height: CGFloat = 0
        var widest: CGFloat = 0
        for row in rows {
            let sizes = row.map { subviews[$0].sizeThatFits(.unspecified) }
            height += (sizes.map(\.height).max() ?? 0)
            widest = max(widest, sizes.map(\.width).reduce(0, +) + horizontalSpacing * CGFloat(max(0, row.count - 1)))
        }
        height += verticalSpacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: proposal.width ?? widest, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(for: subviews, maxWidth: bounds.width) {
            let sizes = row.map { subviews[$0].sizeThatFits(.unspecified) }
            let rowWidth = sizes.map(\.width).reduce(0, +) + horizontalSpacing * CGFloat(max(0, row.count - 1))
            let rowHeight = sizes.map(\.height).max() ?? 0
            var x = bounds.midX - rowWidth / 2
            for (offset, index) in row.enumerated() {
                subviews[index].place(at: CGPoint(x: x, y: y + (rowHeight - sizes[offset].height) / 2), proposal: .unspecified)
                x += sizes[offset].width + horizontalSpacing
            }
            y += rowHeight + verticalSpacing
        }
    }
}
