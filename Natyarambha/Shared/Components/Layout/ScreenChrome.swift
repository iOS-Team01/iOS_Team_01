//
//  ScreenChrome.swift
//  Natyarambha
//
//  Shared page furniture: the top nav bar (`.nav`), the bottom action bar
//  (`.bar`), small print (`.smp`), the search field (`.sf`) and the thin
//  progress track (`.t-bar`).
//

import SwiftUI

/// Top bar that fades into the page, and blurs once content scrolls under it.
struct ScreenNavBar<Leading: View, Center: View, Trailing: View>: View {
    @Environment(\.palette) private var palette
    var isScrolled = false
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var center: () -> Center
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 8) {
            leading()
            Spacer(minLength: 0)
            center()
            Spacer(minLength: 0)
            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .background(alignment: .top) {
            ZStack {
                LinearGradient(stops: [.init(color: palette.bg, location: 0.62), .init(color: .clear, location: 1)],
                               startPoint: .top, endPoint: .bottom)
                    .opacity(isScrolled ? 0 : 1)
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(palette.bg.opacity(0.4))
                    .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.14)).frame(height: 0.5) }
                    .opacity(isScrolled ? 1 : 0)
            }
            .ignoresSafeArea(edges: .top)
            .animation(.easeInOut(duration: 0.25), value: isScrolled)
        }
    }
}

extension ScreenNavBar where Center == EmptyView {
    init(isScrolled: Bool = false, @ViewBuilder leading: @escaping () -> Leading, @ViewBuilder trailing: @escaping () -> Trailing) {
        self.init(isScrolled: isScrolled, leading: leading, center: { EmptyView() }, trailing: trailing)
    }
}

/// Fixed spacer matching a 44pt glass button.
struct NavBarSpacer: View {
    var body: some View { Color.clear.frame(width: 44, height: 44) }
}

/// Bottom area for primary actions, fading up from the page colour.
struct BottomActionBar<Content: View>: View {
    @Environment(\.palette) private var palette
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 10, content: content)
            .padding(.horizontal, 16)
            .padding(.top, 40)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity)
            .background(alignment: .bottom) {
                LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: palette.bg, location: 0.55)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea(edges: .bottom)
            }
    }
}

/// Centered footnote text.
struct SmallPrint: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(.white.opacity(0.7))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 14)
    }
}

/// Thin horizontal progress track.
struct ProgressTrack: View {
    @Environment(\.palette) private var palette
    let fraction: Double
    var height: CGFloat = 6
    var tint: Color?

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.12))
                Capsule()
                    .fill(tint ?? palette.acc)
                    .frame(width: max(0, geo.size.width * min(1, max(0, fraction))))
                    .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.5), value: fraction)
            }
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityValue("\(Int(fraction * 100)) percent")
    }
}

/// Glass search field with a clear button.
struct SearchField: View {
    @Environment(\.palette) private var palette
    let prompt: String
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: 8) {
            AppIcon(kind: .search, size: 18, color: palette.tx2)
                .opacity(0.9)
            TextField("", text: $text, prompt: Text(prompt).foregroundStyle(palette.tx2))
                .focused(isFocused)
                .submitLabel(.search)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(size: 17))
                .foregroundStyle(.white)
                .tint(palette.acc)
                .accessibilityLabel(prompt)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    AppIcon(kind: .clearField, size: 18, color: palette.tx2)
                        .opacity(0.6)
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, 10)
        .frame(height: 44)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(palette.glass)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(isFocused.wrappedValue ? palette.acc : palette.glassLine, lineWidth: 1))
        )
    }
}

/// Round icon badge used at the start of rows (`.t-ic`).
struct IconBadge: View {
    @Environment(\.palette) private var palette
    let kind: AppIconKind
    var locked = false
    var size: CGFloat = 36
    var iconSize: CGFloat = 18

    var body: some View {
        AppIcon(kind: kind, size: iconSize, color: locked ? palette.tx2 : palette.acc)
            .frame(width: size, height: size)
            .background(Circle().fill(locked ? Color.white.opacity(0.08) : palette.acc.opacity(0.12)))
    }
}
