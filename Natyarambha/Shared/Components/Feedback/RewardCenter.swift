//
//  RewardCenter.swift
//  Natyarambha
//
//  The reward surfaces: a small "+N bells" pill that drops from the top, and
//  a banner announcing a new adornment. Both queue, so several rewards from
//  one action show one after another.
//

import SwiftUI
import Observation

@Observable
final class RewardCenter {
    struct Pill: Identifiable, Equatable {
        let id = UUID()
        let bells: Int
        let reason: String
    }

    private(set) var pill: Pill?
    private(set) var banner: Adornment?
    /// Bumps each time bells are added, so the counter can pop.
    private(set) var bellPulse = 0
    /// Called when the learner taps See on the banner.
    var onOpenAdornment: ((String) -> Void)?

    private var pillQueue: [Pill] = []
    private var bannerQueue: [Adornment] = []
    private var pillBusy = false
    private var bannerBusy = false

    func showBells(_ bells: Int, reason: String) {
        pillQueue.append(Pill(bells: bells, reason: reason))
        bellPulse += 1
        runPills()
    }

    func showAdornments(_ list: [Adornment]) {
        bannerQueue += list
        runBanners()
    }

    func openBanner() {
        guard let banner else { return }
        let id = banner.id
        bannerQueue.removeAll()
        dismissBanner(runNext: false)
        onOpenAdornment?(id)
    }

    func dismissBanner(runNext: Bool = true) {
        withAnimation(.timingCurve(0.2, 0.9, 0.25, 1.1, duration: 0.5)) { banner = nil }
        if runNext {
            Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(450))
                self?.bannerBusy = false
                self?.runBanners()
            }
        } else {
            bannerBusy = false
        }
    }

    private func runPills() {
        guard !pillBusy, !pillQueue.isEmpty else { return }
        pillBusy = true
        let next = pillQueue.removeFirst()
        withAnimation(.timingCurve(0.2, 0.9, 0.25, 1.2, duration: 0.45)) { pill = next }
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(1900))
            guard let self else { return }
            withAnimation(.easeOut(duration: 0.3)) { self.pill = nil }
            try? await Task.sleep(for: .milliseconds(350))
            self.pillBusy = false
            self.runPills()
        }
    }

    private func runBanners() {
        guard !bannerBusy, !bannerQueue.isEmpty else { return }
        bannerBusy = true
        let next = bannerQueue.removeFirst()
        withAnimation(.timingCurve(0.2, 0.9, 0.25, 1.1, duration: 0.5)) { banner = next }
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(5200))
            guard let self, self.banner?.id == next.id else { return }
            self.dismissBanner()
        }
    }
}

/// Draws the reward pill and banner over everything.
struct RewardOverlay: View {
    @Environment(RewardCenter.self) private var rewards
    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            VStack {
                if let pill = rewards.pill {
                    HStack(spacing: 8) {
                        BellImage()
                            .scaledToFit()
                            .frame(width: 26, height: 26)
                        Text("+\(pill.bells) bell\(pill.bells > 1 ? "s" : "")")
                            .cssFont(15, .semibold)
                            .foregroundStyle(palette.acc)
                        Text(pill.reason)
                            .font(.system(size: 15))
                            .foregroundStyle(palette.tx2)
                            .lineLimit(1)
                    }
                    .padding(.leading, 8)
                    .padding(.trailing, 16)
                    .frame(height: 40)
                    .background(
                        Capsule()
                            .fill(Color(r: 48, g: 43, b: 44, a: 0.94))
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().stroke(palette.line, lineWidth: 1))
                            .shadow(color: .black.opacity(0.45), radius: 14, y: 10)
                    )
                    .frame(maxWidth: 360)
                    .transition(.offset(y: -24).combined(with: .opacity).combined(with: .scale(scale: 0.9)))
                    .padding(.top, 56)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.updatesFrequently)
                }
                Spacer()
            }
            .allowsHitTesting(false)

            VStack {
                Spacer()
                if let banner = rewards.banner {
                    AdornmentBanner(adornment: banner) { rewards.openBanner() }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .padding(.horizontal, 16)
                        .padding(.bottom, 34)
                }
            }
            .allowsHitTesting(rewards.banner != nil)
        }
    }
}

private struct AdornmentBanner: View {
    @Environment(\.palette) private var palette
    let adornment: Adornment
    let onSee: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            AppIcon(kind: adornment.pillar.icon, size: 26, color: Color(hex: 0x3A1A00))
                .frame(width: 52, height: 52)
                .background(
                    Circle().fill(RadialGradient(
                        colors: [Color(hex: 0xFFE2A6), Color(hex: 0xE8BD7E), Color(hex: 0xA8702C)],
                        center: UnitPoint(x: 0.36, y: 0.28), startRadius: 0, endRadius: 40
                    ))
                    .shadow(color: palette.acc.opacity(0.5), radius: 11)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text("NEW ADORNMENT")
                    .cssFont(12, .regular, tracking: 0.08)
                    .foregroundStyle(palette.acc)
                Text(adornment.name)
                    .cssFont(17, .semibold)
                    .foregroundStyle(.white)
                Text("\(adornment.english) · from \(adornment.pillar.title)")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)

            Button(action: onSee) {
                Text("See")
                    .cssFont(15, .semibold)
                    .foregroundStyle(palette.on)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 44)
                    .background(Capsule().fill(palette.acc))
            }
            .buttonStyle(PressScaleStyle())
        }
        .padding(.leading, 16)
        .padding(.trailing, 14)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(RadialGradient(colors: [palette.c1, palette.c2], center: .topLeading, startRadius: 0, endRadius: 360))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(palette.line, lineWidth: 1))
                .shadow(color: .black.opacity(0.55), radius: 22, y: 18)
        )
        .accessibilityElement(children: .combine)
    }
}
