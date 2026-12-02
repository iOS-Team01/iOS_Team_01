//
//  AppIcon.swift
//  Natyarambha
//
//  The 24×24 line icons from the prototype (`svg.i`: stroke 2, round caps).
//

import SwiftUI

nonisolated enum AppIconKind: Hashable, Sendable {
    case back, forward, close, info, list, profile
    case playTriangleLarge, playTriangle, scroll
    case record, book, attempts, videoCamera, playCircle
    case check, search, clearField, cube, reset, dot, square, grid
    // Theory and Profile
    case lock, smile, spark, music, crown, clock, flag, bookmark, pause, bolt, dash, target, tick
    case feet, hand, lamp, gear, trophy, person
}

struct AppIcon: View {
    let kind: AppIconKind
    var size: CGFloat = 22
    var color: Color = .white
    var lineWidth: CGFloat = 2
    /// Fills the shape as well as stroking it (the bookmarked state).
    var filled = false

    var body: some View {
        VectorCanvas(viewBox: CGRect(x: 0, y: 0, width: 24, height: 24), layers: layers)
            .frame(width: size, height: size)
    }

    private var layers: [VectorLayer] {
        let s = { (d: String) in VectorLayer.stroke(SVGPath.parse(d), color, width: lineWidth) }
        let sc = { (cx: CGFloat, cy: CGFloat, r: CGFloat) in VectorLayer.stroke(.circle(cx, cy, r), color, width: lineWidth) }
        switch kind {
        case .back: return [s("M15 5l-7 7 7 7")]
        case .forward: return [s("M9 5l7 7-7 7")]
        case .close: return [s("M6 6l12 12M18 6L6 18")]
        case .info: return [sc(12, 12, 9), s("M12 11v5M12 8h.01")]
        case .list: return [s("M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01")]
        case .profile:
            return [sc(12, 12, 10), sc(12, 10, 3.2), s("M5.8 18.5c1.6-2.5 3.7-3.5 6.2-3.5s4.6 1 6.2 3.5")]
        case .playTriangleLarge: return [.fill(SVGPath.parse("M6 3l15 9-15 9z"), color)]
        case .playTriangle: return [.fill(SVGPath.parse("M8 5l11 7-11 7z"), color)]
        case .scroll: return [s("M8 9l4-4 4 4M8 15l4 4 4-4")]
        case .record: return [sc(12, 12, 9), .fill(.circle(12, 12, 3), color), sc(12, 12, 3)]
        case .book: return [s("M3 5c4-1 7 0 9 2 2-2 5-3 9-2v14c-4-1-7 0-9 2-2-2-5-3-9-2z")]
        case .attempts: return [.stroke(.rect(4, 4, 16, 16, rx: 4), color, width: lineWidth), sc(12, 12, 3)]
        case .videoCamera: return [.stroke(.rect(3, 6, 13, 12, rx: 3), color, width: lineWidth), s("M16 11l5-3v8l-5-3")]
        case .playCircle:
            let tri = SVGPath.parse("M10 8.5l5 3.5-5 3.5z")
            return [sc(12, 12, 9), .fill(tri, color), .stroke(tri, color, width: lineWidth)]
        case .check: return [s("M5 12l5 5 9-10")]
        case .search: return [sc(11, 11, 7), s("M20 20l-4-4")]
        case .clearField:
            return [.fill(.circle(12, 12, 9), color), .stroke(SVGPath.parse("M9 9l6 6M15 9l-6 6"), Color(hex: 0x1A1A1B), width: lineWidth)]
        case .cube: return [s("M12 3l8 4.5v9L12 21l-8-4.5v-9zM12 12l8-4.5M12 12v9M12 12L4 7.5")]
        case .reset: return [s("M4 12a8 8 0 0 1 14-5.3M20 12a8 8 0 0 1-14 5.3M18 3v4h-4M6 21v-4h4")]
        case .dot: return [sc(12, 12, 9)]
        case .square: return [.stroke(.rect(4, 4, 16, 16, rx: 4), color, width: lineWidth)]
        case .lock: return [.stroke(.rect(5, 11, 14, 9, rx: 2.5), color, width: lineWidth), s("M8 11V8a4 4 0 0 1 8 0v3")]
        case .smile: return [sc(12, 12, 9), s("M8 14.5s1.5 2 4 2 4-2 4-2M9 9.5h.01M15 9.5h.01")]
        case .spark: return [s("M12 3l2.2 5.8L20 11l-5.8 2.2L12 19l-2.2-5.8L4 11l5.8-2.2z")]
        case .music: return [s("M9 18V5l11-2v13"), sc(6.5, 18, 2.5), sc(17.5, 16, 2.5)]
        case .crown: return [s("M4 18h16M5 18L3.5 8l5 4L12 5l3.5 7 5-4L19 18")]
        case .clock: return [sc(12, 12, 9), s("M12 7v5l3 2")]
        case .flag: return [s("M5 21V4M5 4h11l-2 4 2 4H5")]
        case .bookmark:
            let d = SVGPath.parse("M6 4h12v17l-6-4-6 4z")
            return filled ? [.fill(d, color), .stroke(d, color, width: lineWidth)] : [.stroke(d, color, width: lineWidth)]
        case .pause: return [s("M8 5v14M16 5v14")]
        case .bolt: return [s("M13 3L5 14h6l-1 7 8-11h-6z")]
        case .dash: return [s("M7 12h10")]
        case .target: return [sc(12, 12, 9), sc(12, 12, 4.5)]
        case .tick: return [s("M5 12.5l4.5 4.5L19 7.5")]
        case .feet:
            return [s("M8.5 3.5c2 0 3 2.2 3 5.2S10.5 15 8.5 15s-3-3.3-3-6.3 1-5.2 3-5.2zM15.5 9c2 0 3 2 3 4.6s-1 4.9-3 4.9-3-2.3-3-4.9S13.5 9 15.5 9zM7 18.5h3M14 21h3")]
        case .hand:
            return [s("M8 13V5.5a1.5 1.5 0 0 1 3 0V11M11 10.5V4.5a1.5 1.5 0 0 1 3 0V11M14 11V6a1.5 1.5 0 0 1 3 0v8c0 4-3 7-7 7-2.6 0-4.3-1.4-5.4-3.5L3.3 15a1.5 1.5 0 0 1 2.6-1.5L8 16")]
        case .lamp: return [s("M3.5 13h17q-1.2 6-8.5 6t-8.5-6zM12 3.5q3.2 3.6 0 7.2-3.2-3.6 0-7.2zM9 21.5h6")]
        case .gear:
            return [sc(12, 12, 3), s("M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z")]
        case .trophy: return [s("M8 21h8M12 17v4M7 4h10v5a5 5 0 0 1-10 0zM7 6H4a3 3 0 0 0 3 4M17 6h3a3 3 0 0 1-3 4")]
        case .person: return [sc(12, 9, 4), s("M4.5 20c1.6-3.4 4.3-5 7.5-5s5.9 1.6 7.5 5")]
        case .grid:
            return [
                .stroke(.rect(4, 4, 6, 6, rx: 1.5), color, width: lineWidth),
                .stroke(.rect(14, 4, 6, 6, rx: 1.5), color, width: lineWidth),
                .stroke(.rect(4, 14, 6, 6, rx: 1.5), color, width: lineWidth),
                .stroke(.rect(14, 14, 6, 6, rx: 1.5), color, width: lineWidth)
            ]
        }
    }
}


extension AppIconKind {
    /// Icon named in the Theory content JSON.
    init(theoryName name: String) {
        switch name {
        case "book": self = .book
        case "clock": self = .clock
        case "crown": self = .crown
        case "flag": self = .flag
        case "grid": self = .grid
        case "list": self = .list
        case "music": self = .music
        case "smile": self = .smile
        case "target": self = .target
        default: self = .spark
        }
    }
}
