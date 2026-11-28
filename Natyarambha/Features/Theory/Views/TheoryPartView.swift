//
//  TheoryPartView.swift
//  Natyarambha
//
//  One level (#thp): a gallery of temple-arch cards, one per section, and the
//  level test gate.
//

import SwiftUI

struct TheoryPartView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: TheoryFlowViewModel
    let partNumber: Int

    @State private var isScrolled = false

    var body: some View {
        ZStack(alignment: .top) {
            palette.bg.ignoresSafeArea()

            if let part = viewModel.catalog.part(partNumber) {
                ScrollView(showsIndicators: false) {
                    content(part)
                        .padding(.horizontal, 16)
                        .padding(.top, 66)
                        .padding(.bottom, 150)
                }
                .tracksScrolled($isScrolled)
            }

            ScreenNavBar(isScrolled: isScrolled) {
                GlassIconButton(icon: .back, accessibilityLabel: "Back to Theory") { viewModel.back() }
            } trailing: {
                NavBarSpacer()
            }
        }
    }

    private func content(_ part: TheoryPart) -> some View {
        let total = part.modules.count
        let done = viewModel.doneCount(part)
        let complete = done == total
        let currentSection = part.modules.first { !viewModel.isDone($0) && viewModel.isUnlocked($0) }
            .flatMap { viewModel.catalog.section(of: $0) }
        let questions = viewModel.catalog.testQuestions(part: part).count

        return VStack(alignment: .leading, spacing: 0) {
            TheoryEyebrow(text: "Level \(part.number)")
            TheoryTitle(text: part.name, size: part.name.count > 16 ? 36 : 44)
            SubtitleText(text: "\(done) of \(total) modules done · \(part.minutes) min")
                .padding(.top, 4)
            SubtitleText(text: part.subtitle, size: 15)
                .padding(.top, 2)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 14) {
                ForEach(Array(part.sections.enumerated()), id: \.element.id) { k, section in
                    let isLastOdd = k == part.sections.count - 1 && part.sections.count % 2 == 1
                    if isLastOdd {
                        // The odd card sits centred under the grid, at half width.
                        Color.clear.frame(height: 0)
                    } else {
                        archCard(section, number: k + 1, current: currentSection)
                    }
                }
            }
            .padding(.top, 22)

            if part.sections.count % 2 == 1, let last = part.sections.last {
                HStack {
                    Spacer()
                    archCard(last, number: part.sections.count, current: currentSection)
                        .containerRelativeFrame(.horizontal) { w, _ in (w - 32 - 12) / 2 }
                    Spacer()
                }
                .padding(.top, 14)
            }

            testGate(part, complete: complete, questions: questions, total: total)
                .padding(.top, 22)

            SyllabusFootnote()
        }
    }

    // MARK: Arch card

    private func archCard(_ section: TheorySection, number: Int, current: TheorySection?) -> some View {
        let n = section.modules.count
        let done = viewModel.doneCount(section)
        let state: ArchState = done == n ? .done : current?.id == section.id ? .current : done > 0 ? .progress : .idle
        let lit = state != .idle

        return Button {
            viewModel.openSection(section.id)
        } label: {
            VStack(spacing: 0) {
                Text("SECTION \(number)")
                    .cssFont(11, .semibold, tracking: 0.1)
                    .foregroundStyle(lit ? palette.acc : palette.tx2)

                ZStack {
                    Circle().fill(Color.black.opacity(0.25)).frame(width: 60, height: 60)
                    Circle().stroke(Color.white.opacity(0.12), lineWidth: 3).frame(width: 60, height: 60)
                    Circle()
                        .trim(from: 0, to: n > 0 ? CGFloat(done) / CGFloat(n) : 0)
                        .stroke(palette.acc, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 60, height: 60)
                    AppIcon(kind: AppIconKind(theoryName: section.icon), size: 26, color: lit ? palette.acc : palette.tx2)
                }
                .frame(width: 68, height: 68)
                .padding(.top, 10)
                .padding(.bottom, 12)

                Text(section.name)
                    .cssFont(17, .semibold)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                Text("\(n) modules · \(section.minutes) min")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.tx2)
                    .padding(.top, 4)

                Spacer(minLength: 0)

                HStack(spacing: 4) {
                    if state == .done { AppIcon(kind: .tick, size: 13, color: palette.acc, lineWidth: 2.8) }
                    Text(state == .done ? "Done" : state == .current ? "Up next" : "\(done) of \(n)")
                        .cssFont(12, .semibold)
                }
                .foregroundStyle(state == .current ? palette.on : (lit ? palette.acc : palette.tx2))
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(Capsule().fill(state == .current ? palette.acc : (lit ? Color.black.opacity(0.3) : Color.white.opacity(0.08))))
            }
            .padding(.horizontal, 12)
            .padding(.top, 26)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity)
            .frame(height: 256)
            .background(archBackground(lit: lit))
        }
        .buttonStyle(PressScaleStyle(scale: 0.97))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Section \(number), \(section.name). \(done) of \(n) modules done\(state == .current ? ", up next" : "").")
        .accessibilityAddTraits(.isButton)
    }

    private enum ArchState { case idle, progress, current, done }

    private func archBackground(lit: Bool) -> some View {
        ZStack {
            ArchShape(topRadius: 84, bottomRadius: 24)
                .fill(lit
                      ? AnyShapeStyle(RadialGradient(colors: [palette.c1, palette.c2], center: .top, startRadius: 0, endRadius: 280))
                      : AnyShapeStyle(palette.card))
            ArchShape(topRadius: 84, bottomRadius: 24)
                .stroke(lit ? palette.line : Color.white.opacity(0.1), lineWidth: 1)
            ArchShape(topRadius: 78, bottomRadius: 19)
                .inset(by: 6)
                .stroke(palette.acc.opacity(lit ? 0.45 : 0.22), lineWidth: 1)
        }
        .shadow(color: lit ? .black.opacity(0.45) : .clear, radius: 15, y: 14)
    }

    // MARK: Level test gate

    private func testGate(_ part: TheoryPart, complete: Bool, questions: Int, total: Int) -> some View {
        Button {
            viewModel.startPartTest(part)
        } label: {
            HStack(spacing: 14) {
                AppIcon(kind: complete ? .list : .lock, size: 22, color: complete ? Color(hex: 0x2A1200) : Color(hex: 0xF5D9A6))
                    .frame(width: 52, height: 52)
                    .background(
                        Circle().fill(complete ? Color(hex: 0xF5D9A6) : Color(r: 20, g: 8, b: 0, a: 0.3))
                            .overlay(Circle().stroke(Color(r: 245, g: 217, b: 166, a: 0.55), lineWidth: 1.5))
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(part.name) Test")
                        .cssFont(17, .semibold)
                        .foregroundStyle(.white)
                    Text(complete
                         ? "\(questions) questions · Pass mark \(TheoryCatalog.passMark)%"
                         : "Unlocks when all \(total) modules are done · \(questions) questions")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.tx2)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(1)
                }
                .opacity(complete ? 1 : 0.75)
                Spacer(minLength: 0)
                if complete { AppIcon(kind: .forward, size: 16, color: Color(hex: 0xF5D9A6)) }
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
            .background {
                if complete {
                    BronzeSurface()
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color(r: 245, g: 217, b: 166, a: 0.28), lineWidth: 1))
                        .shadow(color: .black.opacity(0.4), radius: 15, y: 14)
                } else {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(LinearGradient(colors: [Color(r: 194, g: 133, b: 53, a: 0.22), Color(r: 94, g: 41, b: 3, a: 0.22)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(
                            RoundedRectangle(cornerRadius: 24)
                                .stroke(Color(r: 194, g: 133, b: 53, a: 0.75), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                        )
                }
            }
        }
        .buttonStyle(PressScaleStyle(scale: 0.98))
    }
}

/// Temple-arch outline: elliptical top corners, small bottom corners.
struct ArchShape: InsettableShape {
    var topRadius: CGFloat
    var bottomRadius: CGFloat
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> ArchShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let rx = r.width / 2
        let ry = min(topRadius, r.height / 2)
        let br = min(bottomRadius, r.width / 2)
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY + ry))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                   control1: CGPoint(x: r.minX, y: r.minY + ry * 0.45),
                   control2: CGPoint(x: r.midX - rx * 0.55, y: r.minY))
        p.addCurve(to: CGPoint(x: r.maxX, y: r.minY + ry),
                   control1: CGPoint(x: r.midX + rx * 0.55, y: r.minY),
                   control2: CGPoint(x: r.maxX, y: r.minY + ry * 0.45))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - br))
        p.addQuadCurve(to: CGPoint(x: r.maxX - br, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + br, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - br), control: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}
