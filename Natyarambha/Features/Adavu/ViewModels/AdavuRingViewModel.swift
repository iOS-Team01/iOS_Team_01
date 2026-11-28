//
//  AdavuRingViewModel.swift
//  Natyarambha
//
//  The spinnable ring of adavus. Rotation is in degrees; the ring snaps to
//  360/N steps and takes the shortest way round to a tapped item.
//

import SwiftUI
import QuartzCore
import Observation

@Observable
final class AdavuRingViewModel {
    let count: Int
    /// Ring rotation in degrees.
    private(set) var rotation: Double = 0

    private var tween: Tween?
    private var ticker: FrameTicker?
    private var lastAngle: Double = 0
    private var moved: Double = 0
    private var velocity: Double = 0
    private var startPoint: CGPoint = .zero
    private var isDragging = false

    /// Ring radius and size of the dots (design points).
    static let radius: CGFloat = 151
    static let boxSize: CGFloat = 360

    init(count: Int) {
        self.count = max(1, count)
    }

    var step: Double { 360 / Double(count) }

    /// Index of the item at the top of the ring.
    var selected: Int {
        let raw = Int((-rotation / step).rounded()) % count
        return (raw + count) % count
    }

    /// Angle of item `i` on screen (0 = top, clockwise).
    func angle(of i: Int) -> Double { Double(i) * step + rotation }

    /// Items grow as they approach the top.
    func scale(of i: Int) -> Double {
        var df = abs(((angle(of: i).truncatingRemainder(dividingBy: 360)) + 540).truncatingRemainder(dividingBy: 360) - 180)
        df = abs(180 - df)
        let k = max(0, 1 - df / step)
        return 1 + 0.28 * k
    }

    // MARK: Gestures

    enum Hit { case core, item(Int), none }

    /// Drag on the ring box. Returns a hit when the gesture was a tap.
    func dragChanged(location: CGPoint, start: CGPoint) {
        let c = CGPoint(x: Self.boxSize / 2, y: Self.boxSize / 2)
        if !isDragging {
            isDragging = true
            tween = nil
            startPoint = start
            moved = 0
            velocity = 0
            lastAngle = Self.angle(start, center: c)
        }
        let a = Self.angle(location, center: c)
        let d = ((a - lastAngle + 540).truncatingRemainder(dividingBy: 360)) - 180
        lastAngle = a
        rotation += d
        moved += abs(d)
        velocity = velocity * 0.6 + d * 0.4
    }

    func dragEnded(location: CGPoint) -> Hit {
        isDragging = false
        if moved < 4 && hypot(location.x - startPoint.x, location.y - startPoint.y) < 10 {
            return hitTest(location)
        }
        spin(to: ((rotation + velocity * 5) / step).rounded() * step)
        return .none
    }

    /// Rotates the shortest way so item `i` reaches the top.
    func go(to i: Int) {
        let half = count / 2
        let dl = ((i - selected + half) % count + count) % count - half
        spin(to: (rotation / step).rounded() * step - Double(dl) * step)
    }

    private func hitTest(_ p: CGPoint) -> Hit {
        let c = CGPoint(x: Self.boxSize / 2, y: Self.boxSize / 2)
        if hypot(p.x - c.x, p.y - c.y) <= 98 { return .core }
        for i in 0..<count {
            let a = angle(of: i) * .pi / 180
            let x = c.x + Self.radius * sin(a), y = c.y - Self.radius * cos(a)
            if hypot(p.x - x, p.y - y) <= 29 * scale(of: i) { return .item(i) }
        }
        return .none
    }

    private static func angle(_ p: CGPoint, center c: CGPoint) -> Double {
        atan2(p.x - c.x, -(p.y - c.y)) * 180 / .pi
    }

    private func spin(to target: Double) {
        tween = Tween(from: rotation, to: target, start: CACurrentMediaTime(), duration: 0.48)
        if ticker == nil {
            ticker = FrameTicker { [weak self] _, now in self?.tick(now) }
        }
        ticker?.start()
    }

    private func tick(_ now: Double) {
        guard let t = tween else {
            ticker?.stop()
            return
        }
        let r = t.value(at: now)
        rotation = r.value
        if r.finished {
            tween = nil
            ticker?.stop()
        }
    }
}
