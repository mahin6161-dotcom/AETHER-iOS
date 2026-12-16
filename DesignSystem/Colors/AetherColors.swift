// AETHER Color System
// Pure black background, white/silver typography, greys
// Album/song cover colour as primary accent

import SwiftUI

// MARK: - Primary Colors
public extension Color {
    // Pure black, used as primary background
    static let aetherBlack = Color("AetherBlack")

    // White type color
    static let aetherWhite = Color("AetherWhite")

    // Silver/grey accents
    static let aetherSilver = Color("AetherSilver")
    static let aetherLightGrey = Color("AetherLightGrey")
    static let aetherMediumGrey = Color("AetherMediumGrey")
    static let aetherDarkGrey = Color("AetherDarkGrey")
}

// MARK: - Glass Colors (liquid glass aesthetic)
public extension Color {
    // Liquid glass frost value
    static let glassFrost = Color("GlassFrost")

    // Glass lens rim colour fringing
    static let glassLens = Color("GlassLens")

    // Lit rim when glass is active
    static let glassLitRim = Color("GlassLitRim")

    // Scrim: 10% black at top to 38% at foot (ambient light)
    static let ambientScrimTop = Color("AmbientScrimTop")
    static let ambientScrimBottom = Color("AmbientScrimBottom")

    // Palette colors from album art (lightness 0.28-0.58)
    static let paletteLow = Color("PaletteLow")   // lightness ~0.28
    static let paletteMid = Color("PaletteMid")   // lightness ~0.43
    static let paletteHigh = Color("PaletteHigh") // lightness ~0.58
}

// MARK: - Accent/Highlight Colors (from album art)
public extension Color {
    static let accentPrimary = Color("AccentPrimary")  // Primary album art colour
    static let accentSecondary = Color("AccentSecondary") // Secondary accent
}

// MARK: - Dividers & Separators
public extension Color {
    static let divider = Color("Divider")
    static let separator = Color("Separator")
}

// MARK: - System Colors (used as bases)
public extension Color {
    static let background = Color(.systemBackground)
    static let secondaryBackground = Color(.secondarySystemBackground)
    static let tertiaryBackground = Color(.tertiarySystemBackground)
    static let label = Color(.label)
    static let secondaryLabel = Color(.secondaryLabel)
    static let tertiaryLabel = Color(.tertiaryLabel)
    static let quaternaryLabel = Color(.quaternaryLabel)
}

// MARK: - Color Asset Names (for Asset Catalog)
// These reference Colors defined in Assets.xcassets
// Asset names match the Color extension names above