//
//  TaalPlayerView.swift
//  Natyarambha
//
//  One layout for the three Taal screens (Jati #t2, Sapta Tala #t3, Nadai
//  #t4): title, speed segment, wheel, syllable lane, pickers and Play.
//

import SwiftUI

struct TaalPlayerView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: TaalFlowViewModel
    let route: TaalRoute

    private var isNadai: Bool { route == .nadai }
    private var playing: Bool { viewModel.isPlaying(route) }

    var body: some View {
        let pattern = viewModel.pattern(for: route)

        ZStack(alignment: .top) {
            palette.bg
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                titleBlock
                    .padding(.horizontal, 24)
                    .padding(.top, 14)

                SpeedSegmentedControl(
                    options: TaalCatalog.speedLabels,
                    selection: Binding(
                        get: { viewModel.selection.speed },
                        set: { viewModel.selectSpeed($0) }
                    ),
                    buttonHeight: 32,
                    fontSize: 15
                )
                .padding(.horizontal, 16)
                .padding(.top, 12)

                TaalWheelView(
                    pattern: pattern,
                    activeIndex: playing ? viewModel.stompIndex : nil,
                    stompCount: viewModel.stompCount,
                    isPlaying: playing,
                    idleCaption: wheelCaption,
                    idleTitle: wheelTitle,
                    idleNumber: wheelNumber,
                    size: route == .jati ? 250 : 200,
                    compact: route != .jati
                ) { index in
                    viewModel.tapBead(pattern.beats[index].action)
                }
                .padding(.top, 14)

                VStack(spacing: 10) {
                    TaalSyllableLane(
                        pattern: pattern,
                        activeIndex: playing ? viewModel.bowlIndex : nil,
                        interval: TaalCatalog.stompMilliseconds / 1000 / Double(viewModel.speedMultiplier)
                    )
                    .frame(maxHeight: .infinity)

                    pickers
                }
                .padding(.top, 10)

                PrimaryButton(action: { viewModel.togglePlay(route) }) {
                    Image(systemName: playing ? "stop.fill" : "play.fill")
                        .font(.system(size: 13))
                    Text(playing ? "Stop" : "Play")
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 8)
            }
        }
    }

    // MARK: Header

    private var topBar: some View {
        HStack {
            GlassIconButton(icon: .back, accessibilityLabel: route == .jati ? "Back to Taalam" : "Back") {
                viewModel.back()
            }
            Spacer()
            HStack(spacing: 10) {
                if route == .saptaTala {
                    GlassIconButton(icon: .grid, accessibilityLabel: "All 35 talas") {
                        viewModel.showGrid()
                    }
                }
                Button {
                    viewModel.showVideo(for: route)
                } label: {
                    HStack(spacing: 8) {
                        AppIcon(kind: .videoCamera, size: 20, color: palette.acc)
                        Text("Watch video")
                            .cssFont(15, .semibold)
                            .foregroundStyle(palette.acc)
                            .lineLimit(1)
                    }
                    .padding(.leading, 14)
                    .padding(.trailing, 16)
                    .frame(height: 44)
                    .background(GlassBackground(shape: Capsule()))
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel("Watch video")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            EyebrowText(text: eyebrow)
            BigTitle(text: title)
            subtitle
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var subtitle: some View {
        let base = viewModel.subtitle(for: route)
        if route == .saptaTala && viewModel.isAdi {
            Text("\(base) · \(Text("★ Adi").bold().foregroundStyle(palette.acc))")
                .font(.system(size: 17))
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            Text(base)
                .font(.system(size: 17))
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var eyebrow: String {
        switch route {
        case .saptaTala: "Taalam · 2"
        case .nadai: "Taalam · 3"
        default: "Taalam · 1"
        }
    }

    private var title: String {
        switch route {
        case .saptaTala: "Sapta Tala"
        case .nadai: "Nadai"
        default: "Jati"
        }
    }

    // MARK: Wheel centre

    private var wheelCaption: String {
        route == .saptaTala ? viewModel.jati.name : "Hands"
    }

    private var wheelTitle: String {
        switch route {
        case .saptaTala: viewModel.tala.name
        case .nadai: "\(viewModel.jati.beats) × \(viewModel.nadai.beats)"
        default: viewModel.jati.name
        }
    }

    private var wheelNumber: Int {
        route == .saptaTala ? viewModel.tala.counts(jati: viewModel.jati) : viewModel.jati.beats
    }

    // MARK: Pickers

    @ViewBuilder
    private var pickers: some View {
        switch route {
        case .saptaTala:
            TaalTalaChips(selected: viewModel.selection.tala, onSelect: viewModel.selectTala)
            TaalJatiPills(selected: viewModel.selection.jati, onSelect: viewModel.selectJati)
        case .nadai:
            Text("Jati · beats in the cycle")
                .taalSectionLabel()
            TaalJatiPills(selected: viewModel.selection.jati, compact: true, onSelect: viewModel.selectJati)
            Text("Nadai · bowls inside each beat")
                .taalSectionLabel()
            TaalJatiPills(selected: viewModel.selection.nadai, compact: true, onSelect: viewModel.selectNadai)
        default:
            TaalJatiPills(selected: viewModel.selection.jati, onSelect: viewModel.selectJati)
        }
    }
}

// MARK: - Pickers

/// The five jati buttons (`.jp`).
struct TaalJatiPills: View {
    @Environment(\.palette) private var palette
    let selected: Int
    var compact = false
    let onSelect: (Int) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(TaalCatalog.jatis.indices, id: \.self) { index in
                let jati = TaalCatalog.jatis[index]
                let active = index == selected
                Button {
                    onSelect(index)
                } label: {
                    VStack(spacing: 0) {
                        Text("\(jati.beats)")
                            .font(.system(size: compact ? 19 : 22, weight: .light, design: .serif))
                            .foregroundStyle(.white)
                        Text(jati.name)
                            .font(.system(size: 11))
                            .foregroundStyle(active ? .white : palette.tx2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: compact ? 46 : 56)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(active ? palette.c1 : palette.glass)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(active ? palette.acc : palette.glassLine, lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel("\(jati.name), \(jati.beats)")
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(.horizontal, 16)
    }
}

/// Horizontal strip of the seven talas (`.ts` / `.tc`).
struct TaalTalaChips: View {
    @Environment(\.palette) private var palette
    let selected: Int
    let onSelect: (Int) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(TaalCatalog.talas.indices, id: \.self) { index in
                        let tala = TaalCatalog.talas[index]
                        let active = index == selected
                        Button {
                            onSelect(index)
                        } label: {
                            VStack(spacing: 2) {
                                Text(tala.name)
                                    .font(.system(size: 16, weight: .semibold, design: .serif))
                                    .foregroundStyle(.white)
                                Text(tala.notation)
                                    .cssFont(13, .regular, tracking: 0.2)
                                    .foregroundStyle(active ? .white : palette.acc)
                            }
                            .padding(.horizontal, 14)
                            .frame(minWidth: 92)
                            .frame(height: 60)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(active ? palette.c1 : palette.glass)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(active ? palette.acc : palette.glassLine, lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(PressScaleStyle())
                        .id(index)
                        .accessibilityAddTraits(active ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16)
            }
            .onAppear { proxy.scrollTo(selected, anchor: .center) }
            .onChange(of: selected) { _, value in
                withAnimation(.easeInOut(duration: 0.3)) { proxy.scrollTo(value, anchor: .center) }
            }
        }
        .frame(height: 60)
    }
}

private extension Text {
    /// `.lb`: 12px, 0.1em, uppercase caption above a picker row.
    func taalSectionLabel() -> some View {
        self.textCase(.uppercase)
            .cssFont(12, .regular, tracking: 0.1)
            .foregroundStyle(.white.opacity(0.7))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
    }
}
