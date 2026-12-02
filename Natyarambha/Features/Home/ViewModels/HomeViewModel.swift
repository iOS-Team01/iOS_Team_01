//
//  HomeViewModel.swift
//  Natyarambha
//
//  Scroll position of the bell rope, bell swing physics and jingles.
//

import SwiftUI
import QuartzCore
import Observation

@Observable
final class HomeViewModel {
    let sections = HomeSection.all
    let rope = RopeGeometry.shared

    /// Continuous scroll position: 0 = first section focused.
    private(set) var position: Double = 2
    /// Swing angle of each bell in degrees.
    private(set) var swing: [Double]
    /// Section whose title is shown (changes with a short fade).
    private(set) var displayedSection = 2
    private(set) var isTitleVisible = true
    /// True once the rope has come to rest on a bell (shows "Start").
    private(set) var isSettled = false

    /// Called when the focused section should open.
    var onOpenSection: ((Int) -> Void)?

    private let sound: SoundPlaying
    private var ticker: FrameTicker?
    private var tween: Tween?
    private var isDragging = false
    private var lastDragY: CGFloat = 0
    private var dragDistance: CGFloat = 0
    private var dragVelocity: CGFloat = 0
    private var restTime: Double = 0
    private var focusedSection = 2

    // Swing physics state per bell.
    private struct Swing { var theta = 0.0, omega = 0.0, x = 0.0, vx = 0.0, ax = 0.0, ready = false }
    private var swings: [Swing]
    private var lastPosition: Double = 2
    private var jingleAccumulator = 0.0
    private var lastJingle = 0.0

    private static let gap: Double = 200

    init(sound: SoundPlaying) {
        self.sound = sound
        swing = Array(repeating: 0, count: HomeSection.all.count)
        swings = Array(repeating: Swing(), count: HomeSection.all.count)
    }

    var focusIndex: Int { Int(position.rounded()) }

    func layout(for index: Int) -> BellLayout {
        BellLayout.make(index: index, position: position, rope: rope)
    }

    /// Layout of the bell nearest the focus (drives the glow and Start button).
    var focusLayout: BellLayout {
        layout(for: max(0, min(sections.count - 1, focusIndex)))
    }

    /// Glow fades as the rope moves away from a bell.
    var glowOpacity: Double {
        max(0, 1 - abs(position - position.rounded()) * 1.4)
    }

    // MARK: Lifecycle

    func setActive(_ active: Bool) {
        if active {
            if ticker == nil {
                ticker = FrameTicker { [weak self] dt, now in self?.tick(dt: dt, now: now) }
            }
            ticker?.start()
        } else {
            ticker?.stop()
        }
    }

    // MARK: Gestures

    func dragChanged(translationY: CGFloat, startY: CGFloat) {
        if !isDragging {
            isDragging = true
            lastDragY = startY
            dragDistance = 0
            dragVelocity = 0
            tween = nil
            isSettled = false
        }
        let y = startY + translationY
        let dy = y - lastDragY
        lastDragY = y
        dragDistance += abs(dy)
        dragVelocity = dragVelocity * 0.6 + dy * 0.4
        let maxPos = Double(sections.count) - 0.7
        setPosition(max(-0.3, min(maxPos, position - Double(dy) / Self.gap)))
    }

    /// Ends a drag. Small movements count as a tap at `location`.
    func dragEnded(at location: CGPoint) {
        isDragging = false
        if dragDistance < 6 {
            if let index = bellIndex(at: location) {
                if focusIndex == index { openFocused() } else { go(to: index) }
            } else {
                go(to: focusIndex)
            }
            return
        }
        go(to: Int((position - Double(dragVelocity) / Self.gap * 7).rounded()))
    }

    func openFocused() {
        onOpenSection?(focusIndex)
    }

    func go(to index: Int) {
        let target = Double(max(0, min(sections.count - 1, index)))
        tween = Tween(from: position, to: target, start: CACurrentMediaTime(), duration: 0.42)
    }

    private func bellIndex(at p: CGPoint) -> Int? {
        // Front-most (closest to the focus) bell wins.
        sections.indices
            .map { (index: $0, layout: layout(for: $0)) }
            .filter { $0.layout.opacity > 0.05 && $0.layout.imageFrame.contains(p) }
            .min { abs($0.layout.distance) < abs($1.layout.distance) }?
            .index
    }

    // MARK: Frame loop

    private func setPosition(_ value: Double) {
        position = value
        let n = max(0, min(sections.count - 1, focusIndex))
        if n != focusedSection {
            focusedSection = n
            withAnimation(.easeInOut(duration: 0.25)) { isTitleVisible = false }
            Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(130))
                guard let self else { return }
                self.displayedSection = self.focusedSection
                withAnimation(.easeInOut(duration: 0.25)) { self.isTitleVisible = true }
            }
        }
    }

    private func tick(dt: Double, now: Double) {
        if let t = tween {
            let r = t.value(at: now)
            setPosition(r.value)
            if r.finished { tween = nil }
        }

        // Start button appears once the rope has rested for ~40 ms.
        let atRest = !isDragging && tween == nil && abs(position - position.rounded()) < 0.01
        if atRest {
            restTime += dt
            if restTime >= 0.04 && !isSettled { isSettled = true }
        } else {
            restTime = 0
            if isSettled { isSettled = false }
        }

        updateSwing(dt: dt, now: now)
    }

    /// Damped pendulum driven by each bell's sideways acceleration.
    private func updateSwing(dt: Double, now: Double) {
        let speed = (position - lastPosition) / dt
        jingleAccumulator += abs(position - lastPosition)
        lastPosition = position
        var angles = swing
        for i in swings.indices {
            let d = Double(i) - position
            let x = Double(rope.at(rope.bellArcLength(offset: CGFloat(d))).point.x)
            var st = swings[i]
            let vx = (x - st.x) / dt
            if st.ready {
                let ax = max(-12000, min(12000, (vx - st.vx) / dt))
                st.ax += (ax - st.ax) * 0.35
                let previousOmega = st.omega
                st.omega += (-55 * st.theta - 4.2 * st.omega + 0.09 * st.ax) * dt
                st.theta = max(-30, min(30, st.theta + st.omega * dt))
                if previousOmega * st.omega < 0, abs(st.theta) > 4, abs(d) < 1.3, now - lastJingle > 0.085 {
                    lastJingle = now
                    sound.jingle(velocity: min(1, abs(st.theta) / 22) * 0.8)
                }
            }
            st.x = x
            st.vx = vx
            st.ready = true
            swings[i] = st
            angles[i] = st.theta
        }
        if angles.enumerated().contains(where: { abs($0.element - swing[$0.offset]) > 0.005 }) {
            swing = angles
        }
        if jingleAccumulator > 0.09 {
            jingleAccumulator = 0
            if now - lastJingle > 0.07 {
                lastJingle = now
                sound.jingle(velocity: min(1, abs(speed) / 3))
            }
        }
    }
}
