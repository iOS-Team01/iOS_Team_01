//
//  SVGPath.swift
//  Natyarambha
//
//  A small SVG path-data parser, so icons and line art use the exact path
//  strings from the prototype. Supports M L H V C S Q T A Z (absolute and
//  relative) with implicit command repeats.
//

import SwiftUI

nonisolated enum SVGPath {

    static func parse(_ d: String) -> Path {
        var path = Path()
        var tokens = Tokenizer(d)
        var command: Character = "M"
        var current = CGPoint.zero
        var start = CGPoint.zero
        var lastControl: CGPoint?
        var lastCommand: Character = " "

        while let token = tokens.next() {
            switch token {
            case .command(let c):
                command = c
                if c == "Z" || c == "z" {
                    path.closeSubpath()
                    current = start
                    lastControl = nil
                    lastCommand = c
                }
                continue
            case .number(let first):
                tokens.pushBack(first)
            }

            let relative = command.isLowercase
            let base = relative ? current : .zero
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: base.x + x, y: base.y + y) }

            switch command.uppercased().first ?? "M" {
            case "M":
                guard let x = tokens.number(), let y = tokens.number() else { return path }
                current = pt(x, y)
                start = current
                path.move(to: current)
                // Subsequent pairs after a moveto are treated as lineto.
                command = relative ? "l" : "L"
                lastControl = nil
            case "L":
                guard let x = tokens.number(), let y = tokens.number() else { return path }
                current = pt(x, y)
                path.addLine(to: current)
                lastControl = nil
            case "H":
                guard let x = tokens.number() else { return path }
                current = CGPoint(x: relative ? current.x + x : x, y: current.y)
                path.addLine(to: current)
                lastControl = nil
            case "V":
                guard let y = tokens.number() else { return path }
                current = CGPoint(x: current.x, y: relative ? current.y + y : y)
                path.addLine(to: current)
                lastControl = nil
            case "C":
                guard let x1 = tokens.number(), let y1 = tokens.number(),
                      let x2 = tokens.number(), let y2 = tokens.number(),
                      let x = tokens.number(), let y = tokens.number() else { return path }
                let c1 = pt(x1, y1), c2 = pt(x2, y2), end = pt(x, y)
                path.addCurve(to: end, control1: c1, control2: c2)
                lastControl = c2
                current = end
            case "S":
                guard let x2 = tokens.number(), let y2 = tokens.number(),
                      let x = tokens.number(), let y = tokens.number() else { return path }
                let reflect = "CcSs".contains(lastCommand) ? lastControl : nil
                let c1 = reflect.map { CGPoint(x: 2 * current.x - $0.x, y: 2 * current.y - $0.y) } ?? current
                let c2 = pt(x2, y2), end = pt(x, y)
                path.addCurve(to: end, control1: c1, control2: c2)
                lastControl = c2
                current = end
            case "Q":
                guard let x1 = tokens.number(), let y1 = tokens.number(),
                      let x = tokens.number(), let y = tokens.number() else { return path }
                let c = pt(x1, y1), end = pt(x, y)
                path.addQuadCurve(to: end, control: c)
                lastControl = c
                current = end
            case "T":
                guard let x = tokens.number(), let y = tokens.number() else { return path }
                let reflect = "QqTt".contains(lastCommand) ? lastControl : nil
                let c = reflect.map { CGPoint(x: 2 * current.x - $0.x, y: 2 * current.y - $0.y) } ?? current
                let end = pt(x, y)
                path.addQuadCurve(to: end, control: c)
                lastControl = c
                current = end
            case "A":
                guard let rx = tokens.number(), let ry = tokens.number(), let rot = tokens.number(),
                      let large = tokens.number(), let sweep = tokens.number(),
                      let x = tokens.number(), let y = tokens.number() else { return path }
                let end = pt(x, y)
                addArc(to: &path, from: current, to: end, rx: rx, ry: ry, rotation: rot, largeArc: large != 0, sweep: sweep != 0)
                current = end
                lastControl = nil
            default:
                _ = tokens.number()
            }
            lastCommand = command
        }
        return path
    }

    /// SVG elliptical arc (endpoint parameterisation) converted to centre form.
    private static func addArc(to path: inout Path, from p0: CGPoint, to p1: CGPoint,
                               rx rxIn: CGFloat, ry ryIn: CGFloat, rotation: CGFloat,
                               largeArc: Bool, sweep: Bool) {
        var rx = abs(rxIn), ry = abs(ryIn)
        guard rx > 0, ry > 0, p0 != p1 else {
            path.addLine(to: p1)
            return
        }
        let phi = rotation * .pi / 180
        let cosP = cos(phi), sinP = sin(phi)
        let dx = (p0.x - p1.x) / 2, dy = (p0.y - p1.y) / 2
        let x1 = cosP * dx + sinP * dy
        let y1 = -sinP * dx + cosP * dy
        let lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lambda > 1 {
            rx *= sqrt(lambda)
            ry *= sqrt(lambda)
        }
        let num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        let den = rx * rx * y1 * y1 + ry * ry * x1 * x1
        var coef = sqrt(max(0, num / den))
        if largeArc == sweep { coef = -coef }
        let cxp = coef * rx * y1 / ry
        let cyp = -coef * ry * x1 / rx
        let cx = cosP * cxp - sinP * cyp + (p0.x + p1.x) / 2
        let cy = sinP * cxp + cosP * cyp + (p0.y + p1.y) / 2

        func angle(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            let a = atan2(ux * vy - uy * vx, ux * vx + uy * vy)
            return a
        }
        let theta1 = angle(1, 0, (x1 - cxp) / rx, (y1 - cyp) / ry)
        var delta = angle((x1 - cxp) / rx, (y1 - cyp) / ry, (-x1 - cxp) / rx, (-y1 - cyp) / ry)
        if !sweep && delta > 0 { delta -= 2 * .pi }
        if sweep && delta < 0 { delta += 2 * .pi }

        // Unit-circle arc mapped onto the rotated ellipse.
        let transform = CGAffineTransform(translationX: cx, y: cy)
            .rotated(by: phi)
            .scaledBy(x: rx, y: ry)
        let steps = max(1, Int(ceil(abs(delta) / (.pi / 2))))
        let seg = delta / CGFloat(steps)
        var t = theta1
        for _ in 0..<steps {
            // Cubic approximation of one arc segment.
            let k = 4.0 / 3.0 * tan(seg / 4)
            let a0 = CGPoint(x: cos(t), y: sin(t))
            let a1 = CGPoint(x: cos(t + seg), y: sin(t + seg))
            let c1 = CGPoint(x: a0.x - k * a0.y, y: a0.y + k * a0.x)
            let c2 = CGPoint(x: a1.x + k * a1.y, y: a1.y - k * a1.x)
            path.addCurve(to: a1.applying(transform), control1: c1.applying(transform), control2: c2.applying(transform))
            t += seg
        }
    }

    private enum Token {
        case command(Character)
        case number(CGFloat)
    }

    private struct Tokenizer {
        private let chars: [Character]
        private var index = 0
        private var pending: CGFloat?

        init(_ s: String) { chars = Array(s) }

        mutating func pushBack(_ n: CGFloat) { pending = n }

        mutating func next() -> Token? {
            if let p = pending {
                pending = nil
                return .number(p)
            }
            skipSeparators()
            guard index < chars.count else { return nil }
            let c = chars[index]
            if c.isLetter && c != "e" && c != "E" {
                index += 1
                return .command(c)
            }
            return readNumber().map { .number($0) }
        }

        mutating func number() -> CGFloat? {
            if let p = pending {
                pending = nil
                return p
            }
            skipSeparators()
            guard index < chars.count, !(chars[index].isLetter && chars[index] != "e") else { return nil }
            return readNumber()
        }

        private mutating func skipSeparators() {
            while index < chars.count, chars[index] == " " || chars[index] == "," || chars[index] == "\n" || chars[index] == "\t" {
                index += 1
            }
        }

        private mutating func readNumber() -> CGFloat? {
            var s = ""
            var seenDot = false
            var seenExp = false
            if index < chars.count, chars[index] == "-" || chars[index] == "+" {
                s.append(chars[index])
                index += 1
            }
            while index < chars.count {
                let c = chars[index]
                if c.isNumber {
                    s.append(c)
                } else if c == "." && !seenDot && !seenExp {
                    seenDot = true
                    s.append(c)
                } else if (c == "e" || c == "E") && !seenExp {
                    seenExp = true
                    s.append(c)
                    if index + 1 < chars.count, chars[index + 1] == "-" || chars[index + 1] == "+" {
                        index += 1
                        s.append(chars[index])
                    }
                } else {
                    break
                }
                index += 1
            }
            guard let v = Double(s) else {
                index += 1
                return nil
            }
            return CGFloat(v)
        }
    }
}
