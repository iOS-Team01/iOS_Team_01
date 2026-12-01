//
//  AdavuCameraView.swift
//  Natyarambha
//

import SwiftUI

struct AdavuCameraView: View {
    @Environment(\.palette) private var palette
    @Bindable var recording: RecordingViewModel

    @State private var isBlinking = false

    var body: some View {
        ZStack {
            // Viewfinder background
            CSSRadialGradient(
                stops: [
                    .init(color: palette.viewfinderInner, location: 0),
                    .init(color: palette.viewfinderOuter, location: 0.75)
                ],
                center: UnitPoint(x: 0.5, y: 0.4),
                extent: .closestSide
            )
            .ignoresSafeArea()

            // Live camera, then the take replaying while it is reviewed
            if recording.isCameraLive && recording.phase != .review {
                CameraPreviewView(
                    session: recording.recorder.captureSession,
                    device: recording.recorder.device
                ) { angle in
                    recording.recorder.setCaptureRotationAngle(angle)
                }
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
            if recording.phase == .review, let take = recording.take {
                LoopingVideoView(url: take)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }

            // Keeps the controls readable over the picture
            if recording.isCameraLive || recording.phase == .review {
                VStack {
                    LinearGradient(colors: [.black.opacity(0.45), .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: 160)
                    Spacer()
                    LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom)
                        .frame(height: 300)
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }

            // Dashed body guide outline centered cleanly
            BodyGuideView()
                .frame(width: 180, height: 360)
                .opacity(recording.phase == .review ? 0 : 0.55)
                .animation(.easeInOut(duration: 0.3), value: recording.phase)

            // Controls layer
            VStack(spacing: 0) {
                // Top control bar
                HStack {
                    GlassIconButton(icon: .close, accessibilityLabel: "Close camera") {
                        recording.close()
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        if recording.phase == .recording {
                            Circle()
                                .fill(Color(hex: 0xFF453A))
                                .frame(width: 9, height: 9)
                                .opacity(isBlinking ? 0.2 : 1.0)
                                .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: isBlinking)
                                .onAppear { isBlinking = true }
                                .onDisappear { isBlinking = false }
                        }

                        Text(recording.title)
                            .cssFont(15, .semibold)
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text(recording.timeText)
                            .font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.tx2)
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 44)
                    .background(GlassBackground(shape: Capsule()))

                    Spacer()

                    Color.clear
                        .frame(width: 44, height: 44)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer()

                // Bottom control area
                VStack(spacing: 18) {
                    Text(recording.caption)
                        .font(.system(size: 15))
                        .foregroundStyle(palette.tx2)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)

                    if recording.isMixing {
                        ProgressView()
                            .tint(.white)
                            .controlSize(.large)
                            .frame(width: 78, height: 78)
                            .padding(.bottom, 20)
                    } else if recording.phase == .review {
                        VStack(spacing: 10) {
                            PrimaryButton("Save recording") {
                                recording.save()
                            }

                            HStack(spacing: 10) {
                                SecondaryButton(title: "Retake") {
                                    recording.retake()
                                }
                                SecondaryButton(title: "Delete", destructive: true) {
                                    recording.delete()
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 20)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    } else {
                        Button {
                            recording.shutterTapped()
                        } label: {
                            ZStack {
                                Circle()
                                    .stroke(Color.white, lineWidth: 4)
                                    .frame(width: 78, height: 78)

                                if recording.phase == .recording {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color(hex: 0xFF453A))
                                        .frame(width: 30, height: 30)
                                } else {
                                    Circle()
                                        .fill(Color(hex: 0xFF453A))
                                        .frame(width: 60, height: 60)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(!recording.isCameraLive)
                        .opacity(recording.isCameraLive ? 1 : 0.4)
                        .padding(.bottom, 20)
                        .accessibilityLabel(recording.phase == .recording ? "Stop recording" : "Start recording")
                    }
                }
            }

            // Permission Dialog
            if recording.isPermissionPromptVisible {
                PermissionPrimingView(
                    title: "Allow camera access?",
                    message: "Practice needs your camera so you can see and record your adavu. Recordings stay on this device.",
                    allowTitle: "Allow camera",
                    onAllow: { recording.allowCamera() },
                    onDeny: { recording.denyCamera() }
                )
                .ignoresSafeArea()
                .zIndex(50)
                .transition(.opacity)
            }
        }
    }
}
