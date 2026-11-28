//
//  ThemePalette.swift
//  Natyarambha
//
//  Colour tokens copied from the prototype's CSS variables.
//  Learn = red and gold, Practice = bronze.
//

import SwiftUI

struct ThemePalette: Equatable {
    let mode: LearningMode
    /// --bg
    let bg: Color
    /// --c1 (gradient light end)
    let c1: Color
    /// --c2 (gradient dark end)
    let c2: Color
    /// --acc (accent)
    let acc: Color
    /// --on (text drawn on the accent)
    let on: Color
    /// --card
    let card: Color
    /// --glass
    let glass: Color
    /// --gl (glass border)
    let glassLine: Color
    /// --line (hairline accent border)
    let line: Color
    /// --tx2
    let tx2: Color = .white.opacity(0.7)
    /// Bottom sheet fill.
    let sheet: Color
    /// Camera screen fill.
    let camera: Color
    /// Camera viewfinder radial gradient, inner colour.
    let viewfinderInner: Color
    /// Camera viewfinder radial gradient, outer colour.
    let viewfinderOuter: Color

    /// Practice mode paints large surfaces with the bronze linear gradient (--grad).
    var usesBronze: Bool { mode == .practice }

    static func == (lhs: ThemePalette, rhs: ThemePalette) -> Bool { lhs.mode == rhs.mode }

    static let learn = ThemePalette(
        mode: .learn,
        bg: Color(hex: 0x1A1A1B),
        c1: Color(hex: 0xA3231B),
        c2: Color(hex: 0x4A0C09),
        acc: Color(hex: 0xE8BD7E),
        on: Color(hex: 0x1A0A05),
        card: Color(hex: 0x242021),
        glass: .white.opacity(0.08),
        glassLine: .white.opacity(0.12),
        line: Color(r: 232, g: 189, b: 126, a: 0.28),
        sheet: Color(r: 38, g: 34, b: 35, a: 0.86),
        camera: Color(hex: 0x121213),
        viewfinderInner: Color(hex: 0x303033),
        viewfinderOuter: Color(hex: 0x101011)
    )

    static let practice = ThemePalette(
        mode: .practice,
        bg: Color(hex: 0x130B05),
        c1: Color(hex: 0xC28535),
        c2: Color(hex: 0x5E2903),
        acc: Color(hex: 0xF5D9A6),
        on: Color(hex: 0x2A1200),
        card: Color(hex: 0x27190D),
        glass: Color(r: 255, g: 236, b: 205, a: 0.09),
        glassLine: Color(r: 255, g: 236, b: 205, a: 0.15),
        line: Color(r: 245, g: 217, b: 166, a: 0.28),
        sheet: Color(r: 42, g: 28, b: 17, a: 0.86),
        camera: Color(hex: 0x0D0805),
        viewfinderInner: Color(hex: 0x3A2616),
        viewfinderOuter: Color(hex: 0x0D0805)
    )

    static func forMode(_ mode: LearningMode) -> ThemePalette {
        mode == .learn ? .learn : .practice
    }

    /// --grad: linear-gradient(158deg, #c28535 0%, #8e5620 30%, #5e2903 62%, #341602 100%)
    static let bronzeStops: [Gradient.Stop] = [
        .init(color: Color(hex: 0xC28535), location: 0),
        .init(color: Color(hex: 0x8E5620), location: 0.30),
        .init(color: Color(hex: 0x5E2903), location: 0.62),
        .init(color: Color(hex: 0x341602), location: 1)
    ]

    private static let bronzeButton = LinearGradient(
        colors: [Color(hex: 0xE2AA5C), Color(hex: 0xC28535)],
        startPoint: .top,
        endPoint: .bottom
    )

    /// Primary button fill (.pri).
    var primaryFill: AnyShapeStyle {
        mode == .practice ? AnyShapeStyle(Self.bronzeButton) : AnyShapeStyle(acc)
    }

    /// Primary button label colour.
    var primaryText: Color { mode == .practice ? Color(hex: 0x2A1200) : on }

    /// Segmented control thumb fill.
    var segmentThumb: AnyShapeStyle {
        mode == .practice ? AnyShapeStyle(Self.bronzeButton) : AnyShapeStyle(c1)
    }

    var segmentSelectedText: Color { mode == .practice ? Color(hex: 0x2A1200) : .white }

    /// Variation card chip background.
    var chipFill: Color { mode == .practice ? Color(r: 20, g: 8, b: 0, a: 0.38) : .white.opacity(0.12) }
}

extension EnvironmentValues {
    @Entry var palette: ThemePalette = .learn
}
