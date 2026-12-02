//
//  Typography.swift
//  Natyarambha
//
//  The prototype uses SF Pro with CSS sizes, weights and letter-spacing in em.
//

import SwiftUI

extension View {
    /// System font at a CSS pixel size with letter-spacing given in `em`.
    func cssFont(_ size: CGFloat, _ weight: Font.Weight = .regular, tracking em: CGFloat = 0) -> some View {
        font(.system(size: size, weight: weight)).tracking(size * em)
    }

    /// Converts a CSS `line-height` multiplier into SwiftUI line spacing.
    func cssLineHeight(_ multiplier: CGFloat, fontSize: CGFloat) -> some View {
        lineSpacing(max(0, fontSize * (multiplier - 1.2)))
    }
}

/// Eyebrow label (`.eb`): 13px, 500, 0.16em, uppercase, accent.
struct EyebrowText: View {
    @Environment(\.palette) private var palette
    let text: String
    var size: CGFloat = 13
    var color: Color?

    var body: some View {
        Text(text.uppercased())
            .cssFont(size, .medium, tracking: 0.16)
            .foregroundStyle(color ?? palette.acc)
    }
}

/// Large light title (`.big`): 300 weight, -0.02em, line-height 1.05.
struct BigTitle: View {
    let text: String
    var size: CGFloat = 44

    var body: some View {
        Text(text)
            .cssFont(size, .light, tracking: -0.02)
            .foregroundStyle(.white)
            .lineLimit(2)
    }
}

/// Subtitle (`.sub`): 17px, secondary colour, line-height 1.35.
struct SubtitleText: View {
    let text: String
    var size: CGFloat = 17

    var body: some View {
        Text(text)
            .font(.system(size: size))
            .foregroundStyle(.white.opacity(0.7))
            .cssLineHeight(1.35, fontSize: size)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Section header (`h2`): 13px, 600, 0.08em, uppercase, margin 28 16 8.
struct SectionHeader: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .cssFont(13, .semibold, tracking: 0.08)
            .foregroundStyle(.white.opacity(0.7))
            .padding(EdgeInsets(top: 28, leading: 16, bottom: 8, trailing: 16))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Screen header block (`.hd`): eyebrow, big title and subtitle.
struct ScreenHeader: View {
    var eyebrow: String
    var title: String
    var subtitle: String
    var titleSize: CGFloat = 44

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            EyebrowText(text: eyebrow)
            BigTitle(text: title, size: titleSize)
            SubtitleText(text: subtitle)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
