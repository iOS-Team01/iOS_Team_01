//
//  MudraCameraView.swift
//  Natyarambha
//

import SwiftUI

struct MudraCameraView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: MudraFlowViewModel

    @State private var isPrivacyVisible: Bool = true
    @State private var pulseGuide: Bool = false

    var body: some View {
        let mudra = viewModel.currentMudra
        let isDoubleHand = viewModel.currentFamily.isDoubleHand
        let accuracy = viewModel.cameraAccuracy
        let isSuccess = viewModel.isCameraPracticeSuccess

        ZStack {
            // Live camera feed (falls back to the viewfinder gradient until the camera is running)
            Group {
                if let session = viewModel.cameraCaptureSession {
                    MudraCameraPreview(session: session) { angle in
                        viewModel.setCameraCaptureRotationAngle(angle)
                    }
                } else {
                    CSSRadialGradient(
                        stops: [
                            .init(color: palette.viewfinderInner, location: 0),
                            .init(color: palette.viewfinderOuter, location: 0.75)
                        ],
                        center: UnitPoint(x: 0.5, y: 0.42),
                        extent: .closestSide
                    )
                }
            }
            .ignoresSafeArea()
            .brightness(isSuccess ? -0.2 : 0)

            // Hand guide silhouette, shown until MediaPipe finds a hand
            HandGlyphView(
                code: mudra.code,
                pair: isDoubleHand,
                color: Color.white.opacity(pulseGuide ? 0.22 : 0.6),
                lineWidth: 2.0,
                height: isDoubleHand ? 230 : 200
            )
            .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: pulseGuide)
            .offset(y: -24)
            .opacity(viewModel.trackedHands.isEmpty ? 1 : 0)
            .animation(.easeInOut(duration: 0.25), value: viewModel.trackedHands.isEmpty)
            .onAppear { pulseGuide = true }
            .onDisappear { pulseGuide = false }
            .allowsHitTesting(false)

            // Live MediaPipe hand skeleton
            MudraSkeletonOverlay(hands: viewModel.trackedHands, frameSize: viewModel.detectionFrameSize)
                .ignoresSafeArea()

            // Safe-area HUD chrome
            VStack(spacing: 0) {
                // Top Bar
                HStack {
                    GlassIconButton(icon: .close, accessibilityLabel: "Close camera") {
                        viewModel.closeCamera()
                    }

                    Spacer()

                    VStack(spacing: 1) {
                        Text("PERFORM MUDRA")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(1.2)
                            .foregroundStyle(palette.acc)

                        Text(mudra.name)
                            .cssFont(16, .semibold)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 6)
                    .frame(minHeight: 44)
                    .background(GlassBackground(shape: Capsule()))

                    Spacer()

                    Color.clear
                        .frame(width: 44, height: 44)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                // Privacy note
                Text("Your camera is processed on your device and never saved.")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.tx2)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.top, 10)
                    .opacity(isPrivacyVisible ? 1.0 : 0.0)
                    .animation(.easeInOut(duration: 0.6), value: isPrivacyVisible)
                    .task {
                        isPrivacyVisible = true
                        try? await Task.sleep(for: .milliseconds(3800))
                        guard !Task.isCancelled else { return }
                        isPrivacyVisible = false
                    }

                // Live recognition status
                recognitionStatus(isDoubleHand: isDoubleHand)
                    .padding(.top, 10)

                Spacer()

                // Bottom Coaching, 5s Hold Progress, Gauge & Skip
                VStack(spacing: 10) {
                    Text(viewModel.cameraCoachingText)
                        .cssFont(17, .semibold)
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.6), radius: 5, y: 2)
                        .frame(minHeight: 24)
                        .padding(.horizontal, 24)
                        .multilineTextAlignment(.center)
                        .monospacedDigit()

                    holdProgressIndicator(accuracy: accuracy)

                    let showReminder = accuracy > 10 && accuracy < 85
                    Button {
                        viewModel.showReferenceSheet()
                    } label: {
                        Text("Need a reminder?")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(palette.acc)
                            .padding(.horizontal, 16)
                            .frame(height: 36)
                            .background(GlassBackground(shape: Capsule()))
                    }
                    .buttonStyle(PressScaleStyle())
                    .opacity(showReminder ? 1 : 0)
                    .disabled(!showReminder)
                    .allowsHitTesting(showReminder)

                    // Bottom row: floating reference on left, centered accuracy gauge
                    ZStack(alignment: .bottom) {
                        circularGauge(accuracy: accuracy)
                            .frame(maxWidth: .infinity)

                        HStack {
                            referenceButton(mudra: mudra, isDoubleHand: isDoubleHand)
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                    }

                    // Skip button below on the same screen
                    Button {
                        viewModel.skipPractice()
                    } label: {
                        HStack(spacing: 6) {
                            Text("Skip")
                                .font(.system(size: 15, weight: .semibold))
                            Image(systemName: "forward.fill")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .frame(height: 42)
                        .background(GlassBackground(shape: Capsule()))
                        .contentShape(Capsule())
                    }
                    .buttonStyle(PressScaleStyle())
                    .opacity(isSuccess ? 0 : 1)
                    .disabled(isSuccess)
                    .allowsHitTesting(!isSuccess)
                    .zIndex(10)
                    .accessibilityLabel("Skip \(mudra.name)")
                }
                .padding(.bottom, 16)
            }
            .zIndex(5)

            // Success Card Modal (#mres)
            if isSuccess {
                successCard(mudra: mudra)
                    .zIndex(20)
            }

            // Permission Dialog
            if viewModel.isCameraPermissionVisible {
                PermissionPrimingView(
                    title: "Allow camera access?",
                    message: "Natyam uses your camera so you can practice your mudras. Nothing is recorded.",
                    allowTitle: "Allow",
                    onAllow: { viewModel.allowCamera() },
                    onDeny: { viewModel.denyCamera() }
                )
                .ignoresSafeArea()
                .zIndex(50)
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    // MARK: - Reference Button

    private func referenceButton(mudra: Mudra, isDoubleHand: Bool) -> some View {
        Button {
            viewModel.showReferenceSheet()
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(Color.clear)
                        .overlay(
                            OrbFill(
                                center: UnitPoint(x: 0.36, y: 0.26),
                                end: 0.85,
                                extent: .closestSide,
                                bronzeInPractice: true
                            )
                        )
                        .clipShape(Circle())
                        .overlay(Circle().stroke(palette.acc, lineWidth: 1.5))
                        .shadow(color: .black.opacity(0.5), radius: 12, y: 8)
                        .frame(width: 68, height: 68)

                    HandGlyphView(
                        code: mudra.code,
                        pair: isDoubleHand,
                        color: palette.acc,
                        lineWidth: 2.2,
                        height: 48
                    )
                }

                Text("REFERENCE")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.0)
                    .foregroundStyle(palette.tx2)
            }
        }
        .buttonStyle(PressScaleStyle())
    }

    // MARK: - Hold Progress Indicator

    private func holdProgressIndicator(accuracy: Double) -> some View {
        let isHolding = accuracy >= MudraFlowViewModel.requiredPracticeAccuracy
        let progress = viewModel.cameraHoldProgress

        return VStack(spacing: 5) {
            Text(
                isHolding
                    ? String(
                        format: "HOLD 90%%+ · %.1f / %.0f s",
                        viewModel.cameraHoldSeconds,
                        MudraFlowViewModel.requiredHoldSeconds
                    )
                    : String(
                        format: "ATTAIN %.0f%%+ FOR %.0f SECONDS",
                        MudraFlowViewModel.requiredPracticeAccuracy,
                        MudraFlowViewModel.requiredHoldSeconds
                    )
            )
            .font(.system(size: 11, weight: .semibold))
            .tracking(0.8)
            .foregroundStyle(isHolding ? palette.acc : palette.tx2)
            .monospacedDigit()

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.14))

                    Capsule()
                        .fill(isHolding ? palette.acc : Color.white.opacity(0.35))
                        .frame(width: geo.size.width * CGFloat(isHolding ? progress : 0))
                        .animation(.linear(duration: 0.1), value: progress)
                }
            }
            .frame(width: 210, height: 6)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(GlassBackground(shape: Capsule()))
        .allowsHitTesting(false)
    }

    // MARK: - Circular Gauge

    private func circularGauge(accuracy: Double) -> some View {
        let gaugeColor: Color = accuracy < 35
            ? Color.white.opacity(0.35)
            : (accuracy < MudraFlowViewModel.requiredPracticeAccuracy ? Color(hex: 0xFFB340) : palette.acc)

        return ZStack {
            Circle()
                .stroke(Color.white.opacity(0.12), lineWidth: 7)
                .frame(width: 100, height: 100)

            Circle()
                .trim(from: 0, to: CGFloat(accuracy / 100.0))
                .stroke(gaugeColor, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 100, height: 100)
                .animation(.linear(duration: 0.15), value: accuracy)

            HStack(alignment: .lastTextBaseline, spacing: 1) {
                Text("\(Int(accuracy))")
                    .font(.system(size: 34, weight: .light, design: .default))
                    .tracking(-0.5)
                    .foregroundStyle(.white)
                    .monospacedDigit()
                Text("%")
                    .font(.system(size: 15))
                    .foregroundStyle(palette.tx2)
            }
        }
        .frame(width: 112, height: 112)
        .allowsHitTesting(false)
    }

    // MARK: - Recognition Status

    private func recognitionStatus(isDoubleHand: Bool) -> some View {
        let status = viewModel.detectionStatus
        return VStack(spacing: 8) {
            HStack(spacing: 8) {
                Circle()
                    .fill(statusColor(status))
                    .frame(width: 8, height: 8)
                Text(statusTitle(status))
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(1.1)
                    .foregroundStyle(.white)
                if let seen = viewModel.detectedMudraID, status != .scanning, status != .needSecondHand {
                    Text("· Seen: \(MudraTaxonomy.displayName(for: seen))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.tx2)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(GlassBackground(shape: Capsule()))
            .animation(.easeInOut(duration: 0.2), value: status)

            // Per-hand checks for double-hand mudras
            if isDoubleHand,
               let left = viewModel.leftHandComponent,
               let right = viewModel.rightHandComponent {
                HStack(spacing: 8) {
                    componentPill(side: "L", component: left)
                    componentPill(side: "R", component: right)
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func componentPill(side: String, component: HandComponentStatus) -> some View {
        HStack(spacing: 6) {
            Image(systemName: component.isMatched ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(component.isMatched ? palette.acc : Color(hex: 0xFFB340))
            Text("\(side): \(MudraTaxonomy.displayName(for: component.expectedMudraID))")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
            Text("seen \(MudraTaxonomy.displayName(for: component.detectedMudraID))")
                .font(.system(size: 11))
                .foregroundStyle(palette.tx2)
        }
        .lineLimit(1)
        .padding(.horizontal, 12)
        .frame(height: 28)
        .background(GlassBackground(shape: Capsule()))
    }

    private func statusTitle(_ status: MudraDetectionUpdate.Status) -> String {
        switch status {
        case .scanning: return "SCANNING"
        case .needSecondHand: return "NEED 2 HANDS"
        case .closeAttempt: return "CLOSE ATTEMPT"
        case .adjustPose: return "ADJUST POSE"
        case .match: return "MATCH"
        }
    }

    private func statusColor(_ status: MudraDetectionUpdate.Status) -> Color {
        switch status {
        case .scanning: return Color.white.opacity(0.45)
        case .needSecondHand, .closeAttempt: return Color(hex: 0xFFB340)
        case .adjustPose: return Color(hex: 0xFF5252)
        case .match: return palette.acc
        }
    }

    // MARK: - Success Modal

    private func successCard(mudra: Mudra) -> some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()
                .onTapGesture {
                    viewModel.finishPractice()
                }

            VStack {
                Spacer()

                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .stroke(palette.acc, lineWidth: 5)
                            .frame(width: 88, height: 88)

                        AppIcon(kind: .check, size: 40, color: palette.acc, lineWidth: 5)

                        BellImage()
                            .frame(width: 36, height: 36 * BellLayout.aspect)
                            .offset(x: 36, y: -24)
                    }
                    .padding(.bottom, 6)

                    Text("Perfect")
                        .cssFont(28, .bold, tracking: -0.01)
                        .foregroundStyle(.white)

                    Text("You held \(mudra.name) with \(Int(viewModel.cameraAccuracy))% accuracy.")
                        .font(.system(size: 16))
                        .foregroundStyle(palette.tx2)

                    Text(String(format: "Held for %.1f s", viewModel.cameraHoldSeconds))
                        .font(.system(size: 14))
                        .foregroundStyle(palette.tx2)

                    VStack(spacing: 10) {
                        PrimaryButton("Next mudra") {
                            viewModel.practiceNextMudra()
                        }

                        SecondaryButton(title: "Try again") {
                            viewModel.retakePractice()
                        }

                        Button("Done") {
                            viewModel.finishPractice()
                        }
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(palette.tx2)
                        .frame(height: 44)
                    }
                    .padding(.top, 14)
                }
                .padding(.horizontal, 20)
                .padding(.top, 30)
                .padding(.bottom, 34)
                .frame(maxWidth: .infinity)
                .background(palette.card)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32))
                .transition(.move(edge: .bottom))
            }
            .ignoresSafeArea(edges: .bottom)
        }
    }
}
