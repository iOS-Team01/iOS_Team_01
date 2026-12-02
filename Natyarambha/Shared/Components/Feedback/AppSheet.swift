//
//  AppSheet.swift
//  Natyarambha
//
//  The prototype's bottom sheet (#sheet): 88% tall, blurred, with a grabber,
//  a large title and a close button. Drag down more than 100pt to dismiss.
//

import SwiftUI
import Observation

@Observable
final class SheetCenter {
    struct Item: Identifiable {
        let id = UUID()
        let title: String
        let content: AnyView
    }

    private(set) var item: Item?
    var isPresented: Bool { item != nil }

    func present<Content: View>(_ title: String, @ViewBuilder content: () -> Content) {
        withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.45)) {
            item = Item(title: title, content: AnyView(content()))
        }
    }

    func dismiss() {
        withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.45)) {
            item = nil
        }
    }
}

struct AppSheetHost: View {
    @Environment(SheetCenter.self) private var sheets
    @Environment(\.palette) private var palette
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.55)
                    .ignoresSafeArea()
                    .opacity(sheets.isPresented ? 1 : 0)
                    .animation(.easeInOut(duration: 0.3), value: sheets.isPresented)
                    .allowsHitTesting(sheets.isPresented)
                    .onTapGesture { sheets.dismiss() }

                if let item = sheets.item {
                    sheet(item, containerHeight: geo.size.height, bottomInset: geo.safeAreaInsets.bottom)
                        .transition(.move(edge: .bottom).combined(with: .offset(y: 40)))
                        .id(item.id)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private func sheet(_ item: SheetCenter.Item, containerHeight: CGFloat, bottomInset: CGFloat) -> some View {
        VStack(spacing: 14) {
            VStack(spacing: 14) {
                Capsule()
                    .fill(Color.white.opacity(0.35))
                    .frame(width: 38, height: 5)
                HStack {
                    Text(item.title)
                        .cssFont(28, .bold)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer()
                    GlassIconButton(icon: .close, accessibilityLabel: "Close") { sheets.dismiss() }
                }
            }
            .contentShape(Rectangle())
            .gesture(dragToDismiss)

            // Content gets at least the full height so it can pin a button
            // to the bottom (the prototype's `margin-top: auto`).
            GeometryReader { geo in
                ScrollView(showsIndicators: false) {
                    item.content
                        .frame(maxWidth: .infinity, minHeight: geo.size.height, alignment: .topLeading)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .padding(.top, 8)
        .padding(.horizontal, 16)
        .padding(.bottom, max(24, bottomInset + 12))
        .frame(maxWidth: .infinity)
        .frame(height: max(360, containerHeight * 0.88), alignment: .top)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 38, topTrailingRadius: 38)
                .fill(palette.sheet)
                .background(.ultraThinMaterial, in: UnevenRoundedRectangle(topLeadingRadius: 38, topTrailingRadius: 38))
                .overlay(
                    UnevenRoundedRectangle(topLeadingRadius: 38, topTrailingRadius: 38)
                        .stroke(Color.white.opacity(0.18), lineWidth: 0.5)
                        .mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .init(x: 0.5, y: 0.03)))
                )
                .shadow(color: .black.opacity(0.4), radius: 20, y: -10)
        )
        .offset(y: dragOffset)
    }

    private var dragToDismiss: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = max(0, value.translation.height)
            }
            .onEnded { _ in
                if dragOffset > 100 {
                    sheets.dismiss()
                    dragOffset = 0
                } else {
                    withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.45)) { dragOffset = 0 }
                }
            }
    }
}

/// Grouped container (.grp): rounded card with 18pt corners.
struct GroupedCard<Content: View>: View {
    @Environment(\.palette) private var palette
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.card)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                    .mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .init(x: 0.5, y: 0.1)))
            )
    }
}

/// Paragraph inside a grouped card (.grp p): 17px, line-height 1.5.
struct GroupedParagraph: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 17))
            .foregroundStyle(.white)
            .cssLineHeight(1.5, fontSize: 17)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Hairline between rows (.row + .row::before), inset 50pt from the left.
struct RowSeparator: View {
    var body: some View {
        Rectangle()
            .fill(Color.white.opacity(0.14))
            .frame(height: 0.5)
            .padding(.leading, 50)
    }
}

/// Standard list row (.row): icon, title and an optional trailing detail.
struct ListRow<Leading: View, Trailing: View>: View {
    var minHeight: CGFloat = 52
    var spacing: CGFloat = 12
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: spacing) {
            leading()
            Spacer(minLength: 0)
            trailing()
        }
        .font(.system(size: 17))
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: minHeight)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Chevron used at the end of rows.
struct RowChevron: View {
    var body: some View {
        AppIcon(kind: .forward, size: 16, color: .white)
            .opacity(0.6)
    }
}
