//
//  AdavuAttemptsView.swift
//  Natyarambha
//

import SwiftUI

struct AdavuAttemptsView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: AdavuFlowViewModel

    var body: some View {
        let adavu = viewModel.currentAdavu
        let attempts = viewModel.currentAttempts

        ZStack(alignment: .top) {
            palette.bg
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Nav bar
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back") {
                        viewModel.back()
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 10)

                // Scroll content
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        EyebrowText(text: "Your attempts", color: palette.acc)
                        Text(adavu.name)
                            .cssFont(44, .light, tracking: -0.02)
                            .foregroundStyle(.white)
                            .padding(.top, 2)
                        Text(attempts.isEmpty
                            ? "No recordings yet. Record your first attempt."
                            : "\(attempts.count) recording\(attempts.count > 1 ? "s" : "") of this adavu")
                            .font(.system(size: 17))
                            .foregroundStyle(palette.tx2)
                            .cssLineHeight(1.35, fontSize: 17)
                            .padding(.top, 2)

                        // List of attempts
                        GroupedCard {
                            if attempts.isEmpty {
                                Text("Your saved takes of \(adavu.name) will appear here.")
                                    .font(.system(size: 15))
                                    .foregroundStyle(palette.tx2)
                                    .padding(.vertical, 28)
                                    .padding(.horizontal, 20)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .multilineTextAlignment(.center)
                            } else {
                                ForEach(attempts.indices.reversed(), id: \.self) { i in
                                    let attempt = attempts[i]
                                    let variationName = adavu.variations[attempt.variation].name

                                    Button {
                                        viewModel.showAttempt(at: i)
                                    } label: {
                                        ListRow(minHeight: 64) {
                                            HStack(spacing: 12) {
                                                AppIcon(kind: .playCircle, size: 24, color: palette.acc)
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text("Attempt \(i + 1)")
                                                        .font(.system(size: 17))
                                                        .foregroundStyle(.white)
                                                    Text("\(variationName) · \(attempt.durationText) · \(attempt.timeText)")
                                                        .font(.system(size: 13))
                                                        .foregroundStyle(palette.tx2)
                                                }
                                            }
                                        } trailing: {
                                            RowChevron()
                                        }
                                    }
                                    .buttonStyle(RowPressStyle())

                                    if i != attempts.indices.first {
                                        RowSeparator()
                                    }
                                }
                            }
                        }
                        .padding(.top, 20)

                        Spacer(minLength: 110)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                }
            }

            // Bottom bar
            VStack {
                Spacer()
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: palette.bg, location: 0.55)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 110)
                .overlay(alignment: .bottom) {
                    PrimaryButton("Record another") {
                        viewModel.openCamera()
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
        }
    }
}
