//
//  Buttons.swift
//  Natyarambha
//
//  Glass icon buttons (.g), primary (.pri) and secondary (.sec / .vbtn) buttons.
//

import SwiftUI

/// iOS-style springy press: scale .95 with an overshooting release.
struct PressScaleStyle: ButtonStyle {
    var scale: CGFloat = 0.95

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(
                configuration.isPressed
                    ? .easeOut(duration: 0.1)
                    : .timingCurve(0.3, 1.4, 0.5, 1, duration: 0.35),
                value: configuration.isPressed
            )
    }
}

/// Row press: highlights the background instead of scaling.
struct RowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .background(configuration.isPressed ? Color.white.opacity(0.07) : .clear)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Glass background used by `.g` elements.
struct GlassBackground<S: Shape>: View {
    @Environment(\.palette) private var palette
    var shape: S
    var fill: Color?

    var body: some View {
        shape
            .fill(fill ?? palette.glass)
            .overlay(shape.stroke(palette.glassLine, lineWidth: 1))
            .overlay(alignment: .top) {
                // inset 0 .5px 0 rgba(255,255,255,.22)
                shape.stroke(Color.white.opacity(0.22), lineWidth: 0.5)
                    .mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .init(x: 0.5, y: 0.12)))
            }
            .shadow(color: .black.opacity(0.22), radius: 7, y: 4)
    }
}

/// 44pt round glass button with an icon.
struct GlassIconButton: View {
    let icon: AppIconKind
    var size: CGFloat = 44
    var iconSize: CGFloat = 22
    var color: Color = .white
    var accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            AppIcon(kind: icon, size: iconSize, color: color)
                .frame(width: size, height: size)
                .background(GlassBackground(shape: Circle()))
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(accessibilityLabel)
    }
}

/// Primary call to action (.pri): 54pt capsule in the accent colour.
struct PrimaryButton<Label: View>: View {
    @Environment(\.palette) private var palette
    var height: CGFloat = 54
    let action: () -> Void
    @ViewBuilder var label: () -> Label

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) { label() }
                .cssFont(17, .semibold)
                .foregroundStyle(palette.primaryText)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(
                    Capsule()
                        .fill(palette.primaryFill)
                        .overlay(
                            Capsule()
                                .stroke(Color.white.opacity(palette.usesBronze ? 0.4 : 0.35), lineWidth: 1)
                                .mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .init(x: 0.5, y: 0.1)))
                        )
                        .shadow(color: palette.usesBronze ? Color(r: 194, g: 133, b: 53, a: 0.3) : palette.acc.opacity(0.28), radius: 11, y: 8)
                )
        }
        .buttonStyle(PressScaleStyle())
    }
}

extension PrimaryButton where Label == Text {
    init(_ title: String, height: CGFloat = 54, action: @escaping () -> Void) {
        self.init(height: height, action: action) { Text(title) }
    }
}

/// Secondary button (.sec): translucent white capsule.
struct SecondaryButton: View {
    @Environment(\.palette) private var palette
    let title: String
    var destructive = false
    /// `.vbtn`: taller, with an accent hairline border.
    var outlined = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .cssFont(17, .semibold)
                .foregroundStyle(destructive ? Color(hex: 0xFF6961) : .white)
                .frame(maxWidth: .infinity)
                .frame(height: outlined ? 54 : 50)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.14))
                        .overlay(Capsule().stroke(outlined ? palette.line : .clear, lineWidth: 1))
                )
        }
        .buttonStyle(PressScaleStyle())
    }
}

/// The Learn/Practice floating button (#fab / #mfab). It tucks 26pt off the
/// screen edge: right side in Learn mode, left side in Practice mode.
struct ModeToggleButton: View {
    @Environment(\.palette) private var palette
    let mode: LearningMode
    let action: () -> Void

    var body: some View {
        let learn = mode == .learn
        Button(action: action) {
            HStack(spacing: 8) {
                AppIcon(kind: learn ? .record : .book, size: 22, color: palette.acc)
                Text(learn ? "Practice" : "Learn")
                    .cssFont(17, .semibold)
                    .foregroundStyle(.white)
            }
            .padding(.leading, learn ? 18 : 42)
            .padding(.trailing, learn ? 42 : 18)
            .frame(height: 52)
            .background(
                Capsule()
                    .fill(Color(r: 60, g: 56, b: 57, a: 0.55))
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(palette.line, lineWidth: 1))
                    .shadow(color: .black.opacity(0.5), radius: 15, y: 10)
            )
        }
        .buttonStyle(PressScaleStyle())
    }
}

/// Places the mode toggle at the bottom, half tucked behind the screen edge.
struct ModeToggleDock: View {
    let mode: LearningMode
    let action: () -> Void

    var body: some View {
        ModeToggleButton(mode: mode, action: action)
            .offset(x: mode == .learn ? 26 : -26)
            .frame(maxWidth: .infinity, alignment: mode == .learn ? .trailing : .leading)
            .padding(.bottom, 16)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .animation(.timingCurve(0.32, 0.72, 0, 1, duration: 0.52), value: mode)
    }
}
