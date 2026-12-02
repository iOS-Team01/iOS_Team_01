//
//  TheoryComponents.swift
//  Natyarambha
//
//  Small building blocks shared by the Theory screens.
//

import SwiftUI

/// Theory eyebrows are sentence case (15, semibold, accent).
struct TheoryEyebrow: View {
    @Environment(\.palette) private var palette
    let text: String

    var body: some View {
        Text(text)
            .cssFont(15, .semibold)
            .foregroundStyle(palette.acc)
    }
}

/// Large screen title that shrinks for long names.
struct TheoryTitle: View {
    let text: String
    var size: CGFloat = 44

    var body: some View {
        Text(text)
            .cssFont(size, .light, tracking: -0.02)
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Module state dot (`.t-st`): done, current or locked.
struct ModuleStatusDot: View {
    enum State { case done, current, locked }
    @Environment(\.palette) private var palette
    let state: State

    var body: some View {
        ZStack {
            switch state {
            case .done:
                Circle().fill(palette.acc)
                AppIcon(kind: .tick, size: 16, color: palette.on, lineWidth: 2.6)
            case .current:
                Circle().stroke(palette.acc, lineWidth: 2)
                AppIcon(kind: .playTriangleLarge, size: 12, color: palette.acc)
            case .locked:
                Circle().fill(Color.white.opacity(0.08))
                AppIcon(kind: .lock, size: 16, color: palette.tx2, lineWidth: 2.6)
            }
        }
        .frame(width: 34, height: 34)
    }
}

/// Card shown for an empty list or a search with no matches.
struct TheoryEmptyCard: View {
    @Environment(\.palette) private var palette
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 6) {
            Text(title)
                .cssFont(19, .semibold)
                .foregroundStyle(.white)
            Text(message)
                .font(.system(size: 15))
                .foregroundStyle(palette.tx2)
                .multilineTextAlignment(.center)
                .cssLineHeight(1.45, fontSize: 15)
            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .cssFont(17, .semibold)
                        .foregroundStyle(palette.primaryText)
                        .padding(.horizontal, 24)
                        .frame(height: 48)
                        .background(Capsule().fill(palette.primaryFill))
                }
                .buttonStyle(PressScaleStyle())
                .padding(.top, 12)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 30)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 20).fill(palette.card))
    }
}

/// Small translucent label (`.chip`).
struct DarkChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(Color.black.opacity(0.35)))
    }
}

/// Section header at the Theory screens' 16pt margin (`h2`).
struct TheoryHeader: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .cssFont(13, .semibold, tracking: 0.08)
            .foregroundStyle(.white.opacity(0.7))
            .padding(.top, 28)
            .padding(.bottom, 8)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Gold gradient used by Test Mode and test gates (Practice palette).
struct BronzeSurface: View {
    var body: some View {
        CSSLinearGradient(angle: 158, stops: ThemePalette.bronzeStops)
    }
}

/// Footnote used on every Theory screen.
struct SyllabusFootnote: View {
    var body: some View {
        SmallPrint(text: "Follows the Gandharva Mahavidyalaya Mandal Bharatanatyam theory syllabus.")
    }
}

/// Reports whether a scroll view has moved, so the nav bar can blur.
struct ScrollOffsetModifier: ViewModifier {
    @Binding var isScrolled: Bool
    var threshold: CGFloat = 8

    func body(content: Content) -> some View {
        content.onScrollGeometryChange(for: Bool.self) { geo in
            geo.contentOffset.y + geo.contentInsets.top > threshold
        } action: { _, scrolled in
            isScrolled = scrolled
        }
    }
}

extension View {
    func tracksScrolled(_ isScrolled: Binding<Bool>) -> some View {
        modifier(ScrollOffsetModifier(isScrolled: isScrolled))
    }
}
