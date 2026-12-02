//
//  AdavuRingView.swift
//  Natyarambha
//

import SwiftUI

struct AdavuRingView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: AdavuFlowViewModel

    @State private var isCorePressed = false

    var body: some View {
        let isLearn = viewModel.isLearn
        let currentAdavu = viewModel.adavus[viewModel.ring.selected]
        let attemptsCount = viewModel.attempts(for: viewModel.ring.selected).count

        ZStack(alignment: .top) {
            palette.bg
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header navigation buttons
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back to Home") {
                        viewModel.back()
                    }
                    Spacer()
                    GlassIconButton(icon: .info, accessibilityLabel: "About adavus") {
                        viewModel.showInfo()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                // Header titles
                VStack(alignment: .leading, spacing: 0) {
                    EyebrowText(text: isLearn ? "Learn" : "Practice", color: palette.acc)
                    Text("Adavus")
                        .cssFont(44, .light, tracking: -0.02)
                        .foregroundStyle(.white)
                        .padding(.top, 2)
                    Text(isLearn ? "Explore and learn the 12 foundational adavus" : "Pick an adavu and record yourself right away")
                        .font(.system(size: 17))
                        .foregroundStyle(palette.tx2)
                        .cssLineHeight(1.35, fontSize: 17)
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 14)

                Spacer(minLength: 8)

                // Ring box (scales down gently only on narrow screens < 375)
                GeometryReader { geo in
                    let ringScale = min(1.0, (geo.size.width - 24) / AdavuRingViewModel.boxSize, (geo.size.height - 16) / AdavuRingViewModel.boxSize)
                    ringBox(currentAdavu: currentAdavu, isLearn: isLearn)
                        .scaleEffect(ringScale)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxHeight: 380)

                // Hint
                Text("Spin")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.tx2)
                    .allowsHitTesting(false)
                    .padding(.top, 35)

                Spacer(minLength: 8)

                // Practice Mode Attempts Pill
                if !isLearn {
                    Button {
                        viewModel.showAttemptsForSelection()
                    } label: {
                        HStack(spacing: 8) {
                            AppIcon(kind: .attempts, size: 20, color: palette.acc)
                            Text(currentAdavu.name)
                                .cssFont(15, .semibold)
                                .foregroundStyle(.white)
                            Text("· " + (attemptsCount > 0 ? "\(attemptsCount) attempt\(attemptsCount > 1 ? "s" : "")" : "No attempts yet"))
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(palette.tx2)
                            AppIcon(kind: .forward, size: 16, color: .white)
                                .opacity(0.6)
                        }
                        .padding(.leading, 16)
                        .padding(.trailing, 12)
                        .frame(height: 44)
                        .background(
                            Capsule()
                                .fill(Color(r: 60, g: 56, b: 57, a: 0.55))
                                .background(.ultraThinMaterial, in: Capsule())
                                .overlay(Capsule().stroke(palette.line, lineWidth: 1))
                                .shadow(color: .black.opacity(0.45), radius: 12, y: 8)
                        )
                    }
                    .buttonStyle(PressScaleStyle())
                    .disabled(attemptsCount == 0)
                    .opacity(attemptsCount == 0 ? 0.55 : 1)
                    .padding(.bottom, 84)
                } else {
                    Color.clear
                        .frame(height: 84)
                        .allowsHitTesting(false)
                }
            }

            // Mode Toggle
            ModeToggleDock(mode: viewModel.mode) {
                viewModel.toggleMode()
            }
            .zIndex(6)
        }
    }

    // MARK: - Ring Box

    private func ringBox(currentAdavu: Adavu, isLearn: Bool) -> some View {
        let ring = viewModel.ring

        return ZStack {
            // Rotating ring of 12 dots
            ZStack {
                ForEach(0..<ring.count, id: \.self) { i in
                    let angleDeg = ring.angle(of: i)
                    let scale = ring.scale(of: i)
                    let isSelected = i == ring.selected

                    dotView(index: i, isSelected: isSelected)
                        .scaleEffect(scale)
                        .rotationEffect(.degrees(-angleDeg)) // keep figure upright
                        .offset(y: -AdavuRingViewModel.radius)
                        .rotationEffect(.degrees(angleDeg))
                }
            }
            .frame(width: AdavuRingViewModel.boxSize, height: AdavuRingViewModel.boxSize)

            // Center core (taps handled cleanly by ringBox dragEnded .core hit test)
            coreLabel(currentAdavu: currentAdavu, isLearn: isLearn)
                .scaleEffect(isCorePressed ? 0.96 : 1.0)
                .animation(.easeOut(duration: 0.12), value: isCorePressed)
        }
        .frame(width: AdavuRingViewModel.boxSize, height: AdavuRingViewModel.boxSize)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let c = AdavuRingViewModel.boxSize / 2
                    let nearCenter = hypot(value.startLocation.x - c, value.startLocation.y - c) <= 98
                    let smallMove = hypot(value.translation.width, value.translation.height) < 8
                    isCorePressed = nearCenter && smallMove
                    ring.dragChanged(location: value.location, start: value.startLocation)
                }
                .onEnded { value in
                    isCorePressed = false
                    let hit = ring.dragEnded(location: value.location)
                    switch hit {
                    case .core:
                        viewModel.openSelectedAdavu()
                    case .item(let i):
                        if i == ring.selected {
                            viewModel.openSelectedAdavu()
                        } else {
                            ring.go(to: i)
                        }
                    case .none:
                        break
                    }
                }
        )
        .accessibilityElement(children: .contain)
    }

    // MARK: - Dot View

    private func dotView(index: Int, isSelected: Bool) -> some View {
        ZStack {
            Circle()
                .fill(Color.clear)
                .overlay(
                    OrbFill(center: UnitPoint(x: 0.35, y: 0.28), end: 1, bronzeInPractice: true)
                )
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(isSelected ? palette.acc : palette.line, lineWidth: 1.5)
                )
                .shadow(
                    color: isSelected ? palette.c1.opacity(0.85) : .clear,
                    radius: isSelected ? 13 : 0
                )
                .overlay {
                    if isSelected {
                        Circle()
                            .stroke(palette.acc.opacity(0.22), lineWidth: 4)
                    }
                }

            DancerFigureView(adavu: index, pose: 0, lineWidth: 3, height: 54)
        }
        .frame(width: 58, height: 58)
    }

    // MARK: - Core Label

    private func coreLabel(currentAdavu: Adavu, isLearn: Bool) -> some View {
        ZStack {
            // Outer dotted ring (-10pt inset -> 216pt size)
            Circle()
                .stroke(palette.line, style: StrokeStyle(lineWidth: 1.5, dash: [2, 6]))
                .frame(width: 216, height: 216)

            // Core fill
            Circle()
                .fill(Color.clear)
                .overlay(
                    OrbFill(center: UnitPoint(x: 0.4, y: 0.28), end: 0.8, bronzeInPractice: true)
                )
                .clipShape(Circle())
                .overlay(Circle().stroke(palette.line, lineWidth: 1))
                .shadow(color: palette.c1.opacity(0.45), radius: 30)
                .frame(width: 196, height: 196)

            VStack(spacing: 4) {
                Text("\(viewModel.ring.selected + 1) OF 12")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(palette.acc)

                Text(currentAdavu.name)
                    .font(.system(size: currentAdavu.name.count > 12 ? 21 : 28, weight: .semibold))
                    .tracking(-0.3)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .padding(.horizontal, 10)

                Text(isLearn ? "TAP TO OPEN" : "TAP TO RECORD")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(palette.acc)
            }
        }
    }
}

#Preview {
    let coordinator = AppCoordinator()
    let viewModel = AdavuFlowViewModel(
        adavus: DefaultAdavuRepository().adavusSync(),
        navigator: coordinator,
        progress: ProgressStore(),
        toasts: ToastCenter(),
        sheets: SheetCenter(),
        haptics: HapticService()
    )
    AdavuRingView(viewModel: viewModel)
        .environment(ToastCenter())
        .environment(SheetCenter())
        .preferredColorScheme(.dark)
}
