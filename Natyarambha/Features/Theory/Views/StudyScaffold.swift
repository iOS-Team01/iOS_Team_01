//
//  StudyScaffold.swift
//  Natyarambha
//
//  Page frame for the screens inside the study cover: a scrolling body, a nav
//  bar that blurs on scroll, and an optional pinned action bar.
//

import SwiftUI

struct StudyScaffold<Leading: View, Center: View, Trailing: View, Content: View, Bar: View>: View {
    @Environment(\.palette) private var palette
    @State private var isScrolled = false

    /// Fraction scrolled (0...1), reported when a binding is given.
    var scrollFraction: Binding<Double>?
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var center: () -> Center
    @ViewBuilder var trailing: () -> Trailing
    @ViewBuilder var content: (ScrollViewProxy) -> Content
    @ViewBuilder var bar: () -> Bar

    var body: some View {
        ZStack(alignment: .top) {
            palette.bg.ignoresSafeArea()

            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    content(proxy)
                        .padding(.horizontal, 16)
                        .padding(.top, 66)
                        .padding(.bottom, 150)
                }
                .tracksScrolled($isScrolled)
                .onScrollGeometryChange(for: Double.self) { geo in
                    let range = geo.contentSize.height - geo.containerSize.height
                    return range > 0 ? min(1, max(0, geo.contentOffset.y / range)) : 1
                } action: { _, value in
                    scrollFraction?.wrappedValue = value
                }
            }

            ScreenNavBar(isScrolled: isScrolled, leading: leading, center: center, trailing: trailing)

            VStack {
                Spacer()
                BottomActionBar(content: bar)
            }
        }
    }
}

/// A 44pt glass button holding any icon, with an on state tinted accent.
struct StudyIconButton: View {
    @Environment(\.palette) private var palette
    let icon: AppIconKind
    var isOn = false
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            AppIcon(kind: icon, size: 22, color: isOn ? palette.acc : .white, filled: isOn)
                .frame(width: 44, height: 44)
                .background(GlassBackground(shape: Circle()))
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(label)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Plain-text button in the nav bar (`Done`).
struct StudyTextButton: View {
    @Environment(\.palette) private var palette
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .cssFont(17, .semibold)
                .foregroundStyle(palette.acc)
                .frame(minHeight: 44)
                .padding(.horizontal, 8)
        }
    }
}

/// Plays the cover's content-in animation whenever the screen changes.
struct StudyEntrance: ViewModifier {
    let token: Int
    @State private var shown = true

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 8)
            .onChange(of: token) { _, _ in
                shown = false
                withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.32)) { shown = true }
            }
    }
}
