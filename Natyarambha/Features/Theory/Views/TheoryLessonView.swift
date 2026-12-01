//
//  TheoryLessonView.swift
//  Natyarambha
//
//  A module's lesson screen: demonstration video (placeholder with working
//  controls), the entry to the reading view, and the completion action.
//

import SwiftUI
import AVFoundation

struct TheoryLessonView: View {
    @Environment(\.palette) private var palette
    @Bindable var study: TheoryStudyViewModel

    var body: some View {
        if let module = study.module, let section = study.section {
            let done = study.isModuleDone
            let next = study.nextModule

            StudyScaffold {
                GlassIconButton(icon: .close, accessibilityLabel: "Close") { study.close() }
            } center: {
                EmptyView()
            } trailing: {
                StudyIconButton(
                    icon: .bookmark,
                    isOn: study.isBookmarked,
                    label: study.isBookmarked ? "Remove bookmark" : "Bookmark this module"
                ) { study.toggleBookmark() }
            } content: { _ in
                VStack(alignment: .leading, spacing: 0) {
                    TheoryEyebrow(text: "Module \(module.index + 1) of \(section.modules.count) · \(section.name)")
                    TheoryTitle(text: module.name, size: module.name.count > 18 ? 34 : 44)
                        .padding(.top, 2)
                    subtitle(module: module, done: done)
                        .padding(.top, 4)

                    video(module)
                        .padding(.top, 20)

                    readButton
                        .padding(.top, 14)

                    SyllabusFootnote()
                }
            } bar: {
                actions(done: done, next: next)
            }
        }
    }

    // MARK: Subtitle

    @ViewBuilder
    private func subtitle(module: TheoryModule, done: Bool) -> some View {
        HStack(spacing: 0) {
            if done {
                AppIcon(kind: .tick, size: 15, color: palette.acc, lineWidth: 2.8)
                Text(" Completed")
                    .cssFont(17, .semibold)
                    .foregroundStyle(palette.acc)
                Text(" · ").foregroundStyle(palette.tx2)
            }
            Text("\(module.minutes) min · Video and reading")
                .foregroundStyle(palette.tx2)
        }
        .font(.system(size: 17))
    }

    // MARK: Video

    private func video(_ module: TheoryModule) -> some View {
        ZStack {
            if let player = study.player {
                // Real demonstration video, letterboxed so the hands are never cropped.
                Color.black
                PlayerLayerView(player: player, gravity: .resizeAspect)
                    .accessibilityHidden(true)
            } else {
                RoundedRectangle(cornerRadius: 24)
                    .fill(RadialGradient(colors: [palette.c1, palette.c2], center: UnitPoint(x: 0.4, y: 0.3),
                                         startRadius: 0, endRadius: 330))
                AppIcon(kind: .smile, size: 150, color: .white, lineWidth: 0.6)
                    .opacity(0.1)
            }

            VStack {
                HStack {
                    DarkChip(text: "Demonstration")
                    Spacer()
                    Text("HD")
                        .cssFont(11, .semibold)
                        .foregroundStyle(palette.tx2)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 9).fill(Color.black.opacity(0.4)))
                }
                Spacer()
            }
            .padding(12)

            Button {
                study.togglePlay()
            } label: {
                AppIcon(kind: study.isPlaying ? .pause : .playTriangleLarge,
                        size: study.isPlaying ? 28 : 30, color: .white, lineWidth: 3.2)
                    .frame(width: 64, height: 64)
                    .background(GlassBackground(shape: Circle()))
            }
            .buttonStyle(PressScaleStyle())
            .accessibilityLabel(study.isPlaying ? "Pause video" : "Play video")
            .offset(y: -10)

            VStack(spacing: 0) {
                Spacer()
                controls
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 8)
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(palette.line, lineWidth: 1))
    }

    private var controls: some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.25)).frame(height: 4)
                    Capsule()
                        .fill(palette.acc)
                        .frame(width: geo.size.width * (study.position / max(1, study.duration)), height: 4)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { study.seek(toFraction: $0.location.x / max(1, geo.size.width)) }
                )
            }
            .frame(height: 30)
            .accessibilityElement()
            .accessibilityLabel("Video position")
            .accessibilityValue("\(TheoryFormat.clock(study.position)) of \(TheoryFormat.clock(study.duration))")
            .accessibilityAdjustableAction { direction in
                study.skip(seconds: direction == .increment ? 5 : -5)
            }

            HStack {
                Text(TheoryFormat.clock(study.position))
                Spacer()
                Button {
                    study.cycleSpeed()
                } label: {
                    Text("\(study.speed.formatted())× speed")
                        .cssFont(12, .semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(minWidth: 60, minHeight: 28)
                        .background(Capsule().fill(Color.black.opacity(0.38)))
                }
                .accessibilityLabel("Playback speed")
                Spacer()
                Text(TheoryFormat.clock(study.duration))
            }
            .font(.system(size: 12))
            .monospacedDigit()
            .foregroundStyle(palette.tx2)
        }
    }

    // MARK: Reading

    private var readButton: some View {
        Button {
            study.openReading()
        } label: {
            HStack(spacing: 14) {
                AppIcon(kind: .book, size: 22, color: palette.on)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 12).fill(palette.acc))
                VStack(alignment: .leading, spacing: 1) {
                    Text("Read the Lesson")
                        .cssFont(17, .semibold)
                        .foregroundStyle(.white)
                    Text("The theory in text · \(study.readingMinutes) min read")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.tx2)
                }
                Spacer(minLength: 0)
                AppIcon(kind: .forward, size: 16, color: .white).opacity(0.5)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 68, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(palette.acc.opacity(0.12))
                    .background(RoundedRectangle(cornerRadius: 20).fill(palette.card))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(palette.line, lineWidth: 1))
            )
        }
        .buttonStyle(PressScaleStyle(scale: 0.98))
    }

    // MARK: Actions

    @ViewBuilder
    private func actions(done: Bool, next: TheoryModule?) -> some View {
        if !done {
            PrimaryButton(action: { study.completeModule() }) {
                Text("Mark as Complete")
                AppIcon(kind: .tick, size: 20, color: palette.primaryText)
            }
        } else {
            let buttons = followUps(next: next)
            ForEach(Array(buttons.prefix(2).enumerated()), id: \.offset) { i, item in
                if i == 0 {
                    PrimaryButton(item.title, action: item.action)
                } else {
                    SecondaryButton(title: item.title, outlined: true, action: item.action)
                }
            }
        }
    }

    /// Buttons offered once the module is done.
    private func followUps(next: TheoryModule?) -> [(title: String, action: () -> Void)] {
        var list: [(String, () -> Void)] = []
        if next == nil && study.isSectionDone {
            list.append(("Take Section Test", { study.openSectionTest() }))
        }
        if let next {
            list.append(("Continue to \(next.name)", { study.continueToNextModule() }))
        }
        if list.isEmpty { list.append(("Done", { study.forceClose() })) }
        return list
    }
}
