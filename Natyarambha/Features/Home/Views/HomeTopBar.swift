//
//  HomeTopBar.swift
//  Natyarambha
//

import SwiftUI

/// "Home" title, earned-bell counter and profile button.
struct HomeTopBar: View {
    @Environment(\.palette) private var palette
    let bellCount: Int
    var profileProgress: Double = 0
    let onProfile: () -> Void

    var body: some View {
        HStack {
            Text("Home")
                .cssFont(34, .bold, tracking: -0.01)
                .foregroundStyle(.white)
            Spacer()
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    BellImage()
                        .frame(width: 22, height: 22 * BellLayout.aspect)
                    Text("\(bellCount)")
                        .cssFont(15, .semibold)
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                }
                .padding(.leading, 10)
                .padding(.trailing, 14)
                .frame(height: 44)
                .background(GlassBackground(shape: Capsule()))
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(bellCount) bells")

                GlassIconButton(icon: .profile, accessibilityLabel: "Profile", action: onProfile)
                    .overlay {
                        // Adornment progress as a thin ring around the button.
                        ZStack {
                            Circle().stroke(Color.white.opacity(0.14), lineWidth: 2.5)
                            Circle()
                                .trim(from: 0, to: profileProgress)
                                .stroke(Color(hex: 0xE8BD7E), style: StrokeStyle(lineWidth: 2.5, lineCap: .butt))
                                .rotationEffect(.degrees(-90))
                        }
                        .padding(-4)
                        .allowsHitTesting(false)
                    }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
}
