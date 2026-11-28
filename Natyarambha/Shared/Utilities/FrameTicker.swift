//
//  FrameTicker.swift
//  Natyarambha
//
//  A display-link driven loop (the prototype's requestAnimationFrame), used
//  by view models for physics, tweens and simulations.
//

import UIKit

final class FrameTicker {
    /// Called every frame with the elapsed time since the last frame (seconds)
    /// and the current timestamp.
    private let onFrame: (_ dt: Double, _ now: Double) -> Void
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private lazy var proxy = Proxy(owner: self)

    init(onFrame: @escaping (_ dt: Double, _ now: Double) -> Void) {
        self.onFrame = onFrame
    }

    var isRunning: Bool { link != nil }

    func start() {
        guard link == nil else { return }
        let l = CADisplayLink(target: proxy, selector: #selector(Proxy.step(_:)))
        l.add(to: .main, forMode: .common)
        link = l
        last = 0
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    fileprivate func step(_ link: CADisplayLink) {
        let now = link.timestamp
        let dt = last == 0 ? 1.0 / 60 : min(0.05, now - last)
        last = now
        onFrame(dt, now)
    }

    /// Breaks the retain cycle between CADisplayLink and its owner.
    private final class Proxy: NSObject {
        weak var owner: FrameTicker?
        init(owner: FrameTicker) { self.owner = owner }
        @objc func step(_ link: CADisplayLink) {
            if let owner { owner.step(link) } else { link.invalidate() }
        }
    }
}

/// A value animated from `from` to `to` with the prototype's cubic ease-out.
struct Tween {
    let from: Double
    let to: Double
    let start: Double
    let duration: Double

    func value(at now: Double) -> (value: Double, finished: Bool) {
        let u = duration <= 0 ? 1 : min(1, (now - start) / duration)
        let e = 1 - pow(1 - u, 3)
        return (from + (to - from) * e, u >= 1)
    }
}
