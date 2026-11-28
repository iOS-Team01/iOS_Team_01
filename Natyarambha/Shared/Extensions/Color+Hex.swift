//
//  Color+Hex.swift
//  Natyarambha
//

import SwiftUI

extension Color {
    /// Creates a colour from a CSS-style hex value, e.g. `Color(hex: 0xA3231B)`.
    nonisolated init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// Creates a colour from CSS `rgba(r, g, b, a)` components.
    nonisolated init(r: Double, g: Double, b: Double, a: Double = 1) {
        self.init(.sRGB, red: r / 255, green: g / 255, blue: b / 255, opacity: a)
    }
}
