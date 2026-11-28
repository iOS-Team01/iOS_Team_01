//
//  TheoryReadingView.swift
//  Natyarambha
//
//  The reading view of a lesson: a one-line summary, long-form text in a
//  serif face, key terms and a Listen button that reads aloud and highlights
//  the paragraph being spoken.
//

import SwiftUI

struct TheoryReadingView: View {
    @Environment(\.palette) private var palette
    @Bindable var study: TheoryStudyViewModel

    @State private var scrollFraction = 0.0

    private var speech: SpeechReader { study.speech }

    var body: some View {
        if let module = study.module, let section = study.section {
            let done = study.isModuleDone
            let blocks = study.lessonBlocks

            ZStack(alignment: .top) {
                StudyScaffold(scrollFraction: $scrollFraction) {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back to the lesson video") { study.closeReading() }
                } center: {
                    EmptyView()
                } trailing: {
                    NavBarSpacer()
                } content: { proxy in
                    VStack(alignment: .leading, spacing: 0) {
                        TheoryEyebrow(text: "Reading · Module \(module.index + 1) of \(section.modules.count)")
                        TheoryTitle(text: module.name, size: module.name.count > 18 ? 34 : 44)
                            .padding(.top, 2)

                        HStack(spacing: 6) {
                            AppIcon(kind: .book, size: 16, color: palette.acc)
                            Text("\(study.readingMinutes) min read · \(section.name)\(done ? " · Completed" : "")")
                                .font(.system(size: 15))
                                .foregroundStyle(palette.tx2)
                        }
                        .padding(.top, 8)

                        listenButton(module)
                            .padding(.top, 16)

                        hero(headline: module.headline, icon: AppIconKind(theoryName: section.icon))
                            .padding(.top, 20)

                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(blocks.enumerated()), id: \.offset) { k, block in
                                if !block.heading.isEmpty {
                                    Text(block.heading)
                                        .font(.system(size: 22, weight: .semibold, design: .serif))
                                        .tracking(-0.22)
                                        .foregroundStyle(.white)
                                        .padding(.top, 26)
                                        .padding(.bottom, 8)
                                }
                                paragraph(block.body, index: k)
                                    .id(k)
                            }
                        }
                        .padding(.top, 24)

                        TheoryHeader(text: "In short")
                        Text(module.text)
                            .font(.system(size: 22, design: .serif).italic())
                            .foregroundStyle(.white)
                            .cssLineHeight(1.35, fontSize: 22)
                            .padding(.leading, 16)
                            .overlay(alignment: .leading) {
                                Rectangle().fill(palette.acc).frame(width: 3)
                            }
                            .padding(.vertical, 2)

                        keyTerms(module)

                        SyllabusFootnote()
                    }
                    .onChange(of: speech.activeIndex) { _, k in
                        guard speech.isActive, k >= 0 else { return }
                        withAnimation(.easeInOut(duration: 0.4)) { proxy.scrollTo(k, anchor: .center) }
                    }
                } bar: {
                    if done {
                        PrimaryButton("Back to Video") { study.closeReading() }
                    } else {
                        PrimaryButton(action: { study.completeModule() }) {
                            Text("Mark as Complete")
                            AppIcon(kind: .tick, size: 20, color: palette.primaryText)
                        }
                    }
                }

                // Reading progress under the nav bar.
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.white.opacity(0.08))
                        Rectangle().fill(palette.acc).frame(width: geo.size.width * scrollFraction)
                    }
                }
                .frame(height: 2)
                .padding(.top, 60)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
    }

    // MARK: Listen

    private func listenButton(_ module: TheoryModule) -> some View {
        let state = speech.lessonID == module.id ? speech.state : .idle
        let title = state == .playing ? "Pause" : state == .paused ? "Resume" : "Listen"
        let detail = state == .playing ? "Reading aloud…" : state == .paused ? "Paused" : "Read this lesson aloud"
        return Button {
            study.toggleSpeech()
        } label: {
            HStack(spacing: 12) {
                AppIcon(kind: state == .playing ? .pause : .playTriangleLarge, size: 16, color: palette.on)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(palette.acc))
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).cssFont(17, .semibold).foregroundStyle(.white)
                    Text(detail).font(.system(size: 13)).foregroundStyle(palette.tx2)
                }
                Spacer(minLength: 0)
                SpeechWaveform(isActive: state == .playing, highlighted: state != .idle)
            }
            .padding(.leading, 8)
            .padding(.trailing, 14)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(
                Capsule()
                    .fill(palette.glass)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(palette.glassLine, lineWidth: 1))
            )
        }
        .buttonStyle(PressScaleStyle(scale: 0.98))
        .accessibilityLabel(state == .playing ? "Pause reading aloud" : state == .paused ? "Resume reading aloud" : "Read this lesson aloud")
    }

    // MARK: Body

    private func hero(headline: String, icon: AppIconKind) -> some View {
        ZStack(alignment: .bottomTrailing) {
            AppIcon(kind: icon, size: 150, color: .white, lineWidth: 1)
                .opacity(0.13)
                .offset(x: 18, y: 22)

            VStack(alignment: .leading, spacing: 8) {
                Text("IN ONE LINE")
                    .cssFont(12, .semibold, tracking: 0.1)
                    .foregroundStyle(palette.acc)
                Text(headline)
                    .font(.system(size: 27, design: .serif).italic())
                    .foregroundStyle(.white)
                    .cssLineHeight(1.2, fontSize: 27)
                    .padding(.trailing, 36)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 22)
        .padding(.top, 26)
        .padding(.bottom, 24)
        .background(
            RoundedRectangle(cornerRadius: 26)
                .fill(RadialGradient(colors: [palette.c1, palette.c2], center: .topLeading, startRadius: 0, endRadius: 420))
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(palette.line, lineWidth: 1))
        )
        .clipShape(RoundedRectangle(cornerRadius: 26))
    }

    private func paragraph(_ text: String, index k: Int) -> some View {
        let highlighted = speech.isActive && speech.activeIndex == k
        return Group {
            if k == 0, let first = text.first {
                Text("\(Text(String(first)).font(.system(size: 62, weight: .semibold, design: .serif)).foregroundStyle(palette.acc))\(String(text.dropFirst()))")
            } else {
                Text(text)
            }
        }
        .font(.system(size: 19, design: .serif))
        .foregroundStyle(.white.opacity(0.92))
        .cssLineHeight(1.6, fontSize: 19)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 16)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(highlighted ? palette.acc.opacity(0.12) : .clear)
                .padding(-8)
                .padding(.bottom, 16)
        )
        .animation(.easeInOut(duration: 0.3), value: highlighted)
    }

    @ViewBuilder
    private func keyTerms(_ module: TheoryModule) -> some View {
        if let terms = study.keyTerms {
            TheoryHeader(text: "Key terms")
            VStack(spacing: 10) {
                ForEach(Array(terms.enumerated()), id: \.offset) { k, term in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 10) {
                            Text("\(k + 1)")
                                .cssFont(13, .semibold)
                                .foregroundStyle(palette.on)
                                .frame(width: 26, height: 26)
                                .background(Circle().fill(palette.acc))
                            Text(term.term).cssFont(17, .semibold).foregroundStyle(.white)
                        }
                        Text(term.meaning)
                            .font(.system(size: 15))
                            .foregroundStyle(palette.tx2)
                            .cssLineHeight(1.45, fontSize: 15)
                            .padding(.leading, 36)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(palette.card)
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.06), lineWidth: 1))
                    )
                }
            }
        } else {
            TheoryHeader(text: "Terms to know")
            FlowLayout(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(module.chips, id: \.self) { chip in
                    Text(chip)
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(palette.card).overlay(Capsule().stroke(palette.line, lineWidth: 1))
                        )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Four bars that dance while reading aloud.
struct SpeechWaveform: View {
    @Environment(\.palette) private var palette
    let isActive: Bool
    let highlighted: Bool

    var body: some View {
        TimelineView(.animation(paused: !isActive)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(spacing: 3) {
                ForEach(0..<4, id: \.self) { i in
                    let phase = (t / 1.0 + Double(i) * 0.15).truncatingRemainder(dividingBy: 1)
                    let height = isActive ? 6 + 14 * (0.5 - 0.5 * cos(phase * 2 * .pi)) : 6
                    Capsule()
                        .fill(palette.acc)
                        .opacity(highlighted ? 1 : 0.5)
                        .frame(width: 3, height: height)
                }
            }
            .frame(height: 22)
        }
        .accessibilityHidden(true)
    }
}
