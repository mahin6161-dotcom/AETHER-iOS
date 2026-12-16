// AETHER Color System
// Pure black background, white/silver typography, greys
// Album/song cover colour as primary accent

import SwiftUI

// MARK: - Primary Colors
extension Color {
    // Pure black, used as primary background
    static let aetherBlack = Color(red: 0, green: 0, blue: 0)

    // White type color
    static let aetherWhite = Color(red: 1, green: 1, blue: 1)

    // Silver/grey accents
    static let aetherSilver = Color(red: 0.8, green: 0.8, blue: 0.8)
    static let aetherLightGrey = Color(red: 0.6, green: 0.6, blue: 0.6)
    static let aetherMediumGrey = Color(red: 0.5, green: 0.5, blue: 0.5)
    static let aetherDarkGrey = Color(red: 0.4, green: 0.4, blue: 0.4)
}

// MARK: - Glass Colors (liquid glass aesthetic)
extension Color {
    // Liquid glass frost value
    static let glassFrost = Color(red: 0.5, green: 0.5, blue: 0.5)

    // Glass lens rim colour fringing
    static let glassLens = Color(red: 0.8, green: 0.8, blue: 0.8)

    // Lit rim when glass is active
    static let glassLitRim = Color(red: 1, green: 1, blue: 1)

    // Scrim: 10% black at top to 38% at foot (ambient light)
    static let ambientScrimTop = Color.black
    static let ambientScrimBottom = Color.black
}

// MARK: - Accent/Highlight Colors (from album art)
extension Color {
    static let accentPrimary = Color(red: 0.5, green: 0.5, blue: 0.5)
    static let accentSecondary = Color(red: 0.4, green: 0.4, blue: 0.4)
}

// MARK: - Dividers & Separators
extension Color {
    static let divider = Color(red: 0.2, green: 0.2, blue: 0.2)
    static let separator = Color(red: 0.2, green: 0.2, blue: 0.2)
}
