//
//  AdornmentsView.swift
//  Natyarambha
//
//  Adornments (#pal): the dancer on a stage and a sheet listing all 18
//  adornments by pillar. Tap an ornament on the dancer or a row to find it.
//

import SwiftUI

struct AdornmentsView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: ProfileViewModel

    var body: some View {
        let ready = viewModel.isEveryAdornmentOn

        ZStack(alignment: .top) {
            palette.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back to Profile") { viewModel.closeAdornments() }
                    Spacer()
                    NavBarSpacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 0) {
                    EyebrowText(text: "Alankaram")
                    BigTitle(text: "Adornments")
                    SubtitleText(text: ready ? "Every adornment is on. Ready to perform."
                                 : "\(viewModel.wornCount) of \(AdornmentRules.all.count) adornments on")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 14)

                stage(ready: ready)
                    .padding(.horizontal, 16)
                    .padding(.top, 14)

                list
                    .padding(.top, 14)
            }
        }
    }

    // MARK: Stage

    private func stage(ready: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28)
                .fill(RadialGradient(colors: [palette.c1, palette.c2], center: UnitPoint(x: 0.5, y: 0.2),
                                     startRadius: 0, endRadius: 330))
            Ellipse()
                .fill(RadialGradient(colors: [Color(r: 255, g: 228, b: 170, a: ready ? 0.5 : 0.22), .clear],
                                     center: .top, startRadius: 0, endRadius: 170))
                .frame(width: 280, height: 220)
                .frame(maxHeight: .infinity, alignment: .top)

            DancerView.Interactive(earned: viewModel.worn, highlighted: viewModel.selectedOrnament) { id in
                viewModel.pickOrnament(id)
            }
            .frame(width: 186, height: 256)
            .padding(.top, 8)
            .frame(maxHeight: .infinity, alignment: .top)

            Text("Tap an ornament")
                .cssFont(12, .semibold)
                .foregroundStyle(palette.acc)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.black.opacity(0.35)))
                .padding(10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .allowsHitTesting(false)
        }
        .frame(height: 270)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(palette.line, lineWidth: 1))
    }

    // MARK: List

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    demoCard
                    ForEach(Pillar.allCases, id: \.self) { pillar in
                        HStack {
                            Text("\(pillar.title.uppercased()) · \(pillar.bodyArea.uppercased())")
                                .cssFont(13, .semibold, tracking: 0.08)
                                .foregroundStyle(.white.opacity(0.7))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Spacer()
                            Text("\(viewModel.wornCount(in: pillar)) of \(AdornmentRules.adornments(of: pillar).count)")
                                .font(.system(size: 13))
                                .foregroundStyle(palette.acc)
                        }
                        .padding(.top, 22)
                        .padding(.bottom, 8)
                        .padding(.horizontal, 4)

                        ForEach(AdornmentRules.adornments(of: pillar)) { adornment in
                            row(adornment, pillar: pillar)
                                .id(adornment.id)
                        }
                    }
                    Text("Ornament names follow the Tamil tradition. Your teacher may use other names.")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 14)
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 48)
            }
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                    .fill(palette.card)
                    .shadow(color: .black.opacity(0.35), radius: 15, y: -10)
                    .ignoresSafeArea(edges: .bottom)
            )
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28))
            .onChange(of: viewModel.selectedOrnament) { _, id in
                if let id { withAnimation(.easeInOut(duration: 0.3)) { proxy.scrollTo(id, anchor: .center) } }
            }
        }
    }

    private var demoCard: some View {
        VStack(spacing: 4) {
            HStack {
                Text("Demo · preview the dancer at any stage")
                Spacer()
                if viewModel.isPreviewing {
                    Button("Use my progress") { viewModel.useMyProgress() }
                        .cssFont(13, .semibold)
                        .foregroundStyle(palette.acc)
                        .frame(minHeight: 32)
                }
            }
            Slider(
                value: Binding(
                    get: { (viewModel.previewFraction ?? 0) * 100 },
                    set: { viewModel.previewFraction = $0 / 100 }
                ),
                in: 0...100
            )
            .tint(palette.acc)
            .accessibilityLabel("Preview progress")
            HStack {
                Text(viewModel.isPreviewing ? "Preview" : "Your progress")
                Spacer()
                Text("\(viewModel.wornCount) of \(AdornmentRules.all.count)")
                    .cssFont(13, .semibold)
                    .foregroundStyle(palette.acc)
            }
        }
        .font(.system(size: 13))
        .foregroundStyle(palette.tx2)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06)))
        .padding(.top, 12)
    }

    private func row(_ adornment: Adornment, pillar: Pillar) -> some View {
        let on = viewModel.worn.contains(adornment.id)
        let selected = viewModel.selectedOrnament == adornment.id
        let next = viewModel.status.next[pillar]
        return Button {
            viewModel.pickOrnament(adornment.id)
        } label: {
            HStack(spacing: 12) {
                AppIcon(kind: pillar.icon, size: 19, color: on ? Color(hex: 0x3A1A00) : palette.tx2)
                    .frame(width: 40, height: 40)
                    .background(
                        Circle()
                            .fill(on ? AnyShapeStyle(RadialGradient(colors: [Color(hex: 0xFFE2A6), Color(hex: 0xE8BD7E), Color(hex: 0xA8702C)],
                                                                    center: UnitPoint(x: 0.36, y: 0.28), startRadius: 0, endRadius: 28))
                                     : AnyShapeStyle(Color.white.opacity(0.07)))
                            .overlay(Circle().stroke(on ? .clear : Color.white.opacity(0.1), lineWidth: 1))
                    )
                VStack(alignment: .leading, spacing: 0) {
                    Text(adornment.name).cssFont(17, .semibold).foregroundStyle(.white)
                    Text("\(adornment.english) · \(adornment.area)")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.tx2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                status(on: on, isNext: next?.adornment.id == adornment.id, pillar: pillar, next: next)
            }
            .padding(8)
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14).fill(selected ? Color(r: 232, g: 189, b: 126, a: 0.12) : .clear))
            .contentShape(Rectangle())
            .animation(.easeOut(duration: 0.2), value: selected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(adornment.name), \(adornment.english), \(on ? "worn" : "locked")")
    }

    @ViewBuilder
    private func status(on: Bool, isNext: Bool, pillar: Pillar, next: NextAdornment?) -> some View {
        if on {
            HStack(spacing: 4) {
                AppIcon(kind: .tick, size: 14, color: palette.acc, lineWidth: 3)
                Text("Worn").cssFont(13, .semibold)
            }
            .foregroundStyle(palette.acc)
        } else {
            Text(isNext ? (viewModel.needText(pillar) ?? "Locked") : "Locked")
                .font(.system(size: 13))
                .foregroundStyle(palette.tx2)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 120, alignment: .trailing)
        }
    }
}
