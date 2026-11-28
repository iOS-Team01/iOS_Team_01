//
//  AdavuSheets.swift
//  Natyarambha
//

import SwiftUI

/// Sheet explaining adavus (#info).
struct AdavuInfoSheet: View {
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Adavus are the basic units of footwork in Bharatanatyam. Every dance is built from them, so learning them well comes first.")
                .font(.system(size: 17))
                .foregroundStyle(palette.tx2)
                .cssLineHeight(1.35, fontSize: 17)

            GroupedCard {
                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .dot, size: 22, color: palette.acc)
                        Text("Spin the ring to choose an adavu")
                            .font(.system(size: 17))
                            .foregroundStyle(.white)
                    }
                } trailing: {
                    EmptyView()
                }

                RowSeparator()

                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .check, size: 22, color: palette.acc)
                        Text("Tap the centre to open it")
                            .font(.system(size: 17))
                            .foregroundStyle(.white)
                    }
                } trailing: {
                    EmptyView()
                }

                RowSeparator()

                ListRow {
                    HStack(spacing: 12) {
                        AppIcon(kind: .square, size: 22, color: palette.acc)
                        Text("Use Practice to record right away")
                            .font(.system(size: 17))
                            .foregroundStyle(.white)
                    }
                } trailing: {
                    EmptyView()
                }
            }
        }
        .padding(.top, 4)
    }
}

/// Sheet displaying full adavu demonstration video.
struct AdavuVideoSheet: View {
    @Environment(\.palette) private var palette
    var adavuIndex: Int = 0
    var adavuName: String = ""
    let onPractice: () -> Void

    @State private var isPlaying = false
    @State private var currentPose = 0
    @State private var progress: Double = 0

    var body: some View {
        VStack(spacing: 14) {
            Button {
                isPlaying.toggle()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(LinearGradient(
                            colors: [.black, palette.c2],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .aspectRatio(16 / 9, contentMode: .fit)

                    DancerFigureView(adavu: adavuIndex, pose: currentPose, lineWidth: 3.0, height: 110)
                        .opacity(isPlaying ? 0.9 : 0.35)

                    Circle()
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 60, height: 60)
                        .overlay {
                            if isPlaying {
                                HStack(spacing: 5) {
                                    RoundedRectangle(cornerRadius: 2).fill(.white).frame(width: 4, height: 18)
                                    RoundedRectangle(cornerRadius: 2).fill(.white).frame(width: 4, height: 18)
                                }
                            } else {
                                AppIcon(kind: .playTriangle, size: 28, color: .white)
                            }
                        }
                        .opacity(isPlaying ? 0.35 : 1.0)

                    // Bottom scrubber bar
                    VStack {
                        Spacer()
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.2))
                                Capsule().fill(palette.acc).frame(width: geo.size.width * progress)
                            }
                        }
                        .frame(height: 4)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 10)
                    }
                }
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 4) {
                Text("A full demonstration with counts and rhythm. ")
                    .font(.system(size: 17))
                    .foregroundStyle(palette.tx2)
                + Text("[Open in YouTube](https://youtu.be/hrXxqPRtPYk)")
                    .font(.system(size: 15))
                    .foregroundStyle(palette.acc)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 20)

            PrimaryButton("Practice now") {
                onPractice()
            }
        }
        .padding(.top, 4)
        .task(id: isPlaying) {
            guard isPlaying else { return }
            var tick = 0
            while !Task.isCancelled && isPlaying {
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled && isPlaying else { break }
                tick += 1
                currentPose = tick % 4
                progress = progress >= 1.0 ? 0.0 : min(1.0, progress + 0.05)
            }
        }
    }
}

/// Sheet previewing a recorded attempt with delete option.
struct AttemptPlaybackSheet: View {
    @Environment(\.palette) private var palette
    var adavuIndex: Int = 0
    var variationIndex: Int = 0
    var durationSeconds: Int = 6
    let detail: String
    let onDelete: () -> Void

    @State private var isPlaying = false
    @State private var progress: Double = 0
    @State private var poseTick = 0

    var body: some View {
        VStack(spacing: 14) {
            Button {
                if progress >= 1.0 { progress = 0 }
                isPlaying.toggle()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(hex: 0x121213))
                        .aspectRatio(16 / 9, contentMode: .fit)

                    DancerFigureView(
                        adavu: adavuIndex,
                        pose: (variationIndex + poseTick) % 4,
                        lineWidth: 3.0,
                        height: 110
                    )
                    .opacity(isPlaying ? 0.85 : 0.28)

                    Text("Recording preview")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.tx2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 9))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(12)

                    Circle()
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 60, height: 60)
                        .overlay {
                            if isPlaying {
                                HStack(spacing: 5) {
                                    RoundedRectangle(cornerRadius: 2).fill(.white).frame(width: 4, height: 18)
                                    RoundedRectangle(cornerRadius: 2).fill(.white).frame(width: 4, height: 18)
                                }
                            } else {
                                AppIcon(kind: .playTriangle, size: 28, color: .white)
                            }
                        }
                        .opacity(isPlaying ? 0.35 : 1.0)

                    // Progress bar at bottom
                    VStack {
                        Spacer()
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.2))
                                Capsule().fill(palette.acc).frame(width: geo.size.width * progress)
                            }
                        }
                        .frame(height: 4)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 10)
                    }
                }
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)

            Text(detail)
                .font(.system(size: 17))
                .foregroundStyle(palette.tx2)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 20)

            SecondaryButton(title: "Delete recording", destructive: true) {
                onDelete()
            }
        }
        .padding(.top, 4)
        .task(id: isPlaying) {
            guard isPlaying else { return }
            let totalMs = max(1200, durationSeconds * 1000)
            let stepMs = 200
            let stepFrac = Double(stepMs) / Double(totalMs)
            while !Task.isCancelled && isPlaying {
                try? await Task.sleep(for: .milliseconds(stepMs))
                guard !Task.isCancelled && isPlaying else { break }
                poseTick += 1
                let next = progress + stepFrac
                if next >= 1.0 {
                    progress = 1.0
                    isPlaying = false
                } else {
                    progress = next
                }
            }
        }
    }
}
