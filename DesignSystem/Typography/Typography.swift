// AETHER Typography System
// Role-based typefaces: Pinyon Script, EB Garamond, Montserrat
// https://developer.apple.com/fonts/

import SwiftUI

// MARK: - Typeface Names (registered in Assets.xcassets)
// These fonts must be added to the Xcode project and included in Asset Catalog

// Pinyon Script: For names of pages and the wordmark (all in capitals)
// Only capital letters; a name all in capitals goes in the serif's capitals
// Weight available: Regular
public struct PinyonScript {
    public static var wordmark: Font {
        .custom("PinyonScript", size: 72)  // Large wordmark size
    }

    public static var pageName: Font {
        .custom("PinyonScript", size: 36)  // Page/section names
    }

    public static var strapline: Font {
        .custom("PinyonScript", size: 24)  // Labels, plain spaced capitals
    }
}

// EB Garamond: For section headings and reading
// Multiple weights available
public struct EBGaramond {
    // Regular weight for body reading
    public static var regular: Font {
        .custom("EBGaramond", size: 17)  // Default body size
    }

    // Medium weight for headings
    public static var medium: Font {
        .custom("EBGaramond-Medium", size: 24)
    }

    // Semibold for section titles
    public static var semibold: Font {
        .custom("EBGaramond-Semibold", size: 32)
    }

    // Bold for major titles
    public static var bold: Font {
        .custom("EBGaramond-Bold", size: 44)
    }
}

// Montserrat: For names of things (tracks, settings, menu entries)
// A name all in capitals goes in the serif's capitals
// Available: Regular, Medium, Bold, Black
public struct Montserrat {
    public static var small: Font {
        .custom("Montserrat", size: 11)
    }

    public static var regular: Font {
        .custom("Montserrat", size: 17)
    }

    public static var medium: Font {
        .custom("Montserrat-Medium", size: 20)
    }

    public static var bold: Font {
        .custom("Montserrat-Bold", size: 24)
    }

    public static var black: Font {
        .custom("Montserrat-Black", size: 32)
    }

    // Capitals variant (all caps) - use .capitalize() modifier in SwiftUI
    public static var capitalized: Font {
        .custom("Montserrat", size: 17)
    }
}

// MARK: - Role-Based Typography Helpers

// Apply the correct typeface for a given role
public func font(for role: String, size: CGFloat) -> Font {
    switch role.lowercased() {
    case "wordmark", "page-name":
        // Pinyon Script for page names/wordmark
        return .custom("PinyonScript", size: size)
    case "heading", "section":
        // EB Garamond for section headings
        return .custom("EBGaramond", size: size)
    case "name", "track", "setting", "menu":
        // Montserrat capitals for names of things
        return .custom("Montserrat", size: size)
    default:
        // Default to system font
        return .system(size: size)
    }
}

// MARK: - Text Styles (AETHER-specific)

public enum AetherTextStyle {
    case wordmark       // Pinyon Script, large
    case pageTitle      // Pinyon Script, medium
    case sectionHeading // EB Garamond
    case trackName      // Montserrat
    case caption        // Small Montserrat/silver
    case metadata       // Tiny silver text

    // Returns a SwiftUI Text with appropriate font and color
    public func text(_ string: String) -> Text {
        switch self {
        case .wordmark:
            return Text(string).font(PinyonScript.wordmark).foregroundColor(.aetherWhite)
        case .pageTitle:
            return Text(string).font(PinyonScript.pageName).foregroundColor(.aetherWhite)
        case .sectionHeading:
            return Text(string).font(EBGaramond.medium).foregroundColor(.aetherWhite)
        case .trackName:
            return Text(string).font(Montserrat.bold).foregroundColor(.aetherWhite)
        case .caption:
            return Text(string).font(Montserrat.regular).foregroundColor(.aetherSilver)
        case .metadata:
            return Text(string).font(Montserrat.small).foregroundColor(.aetherMediumGrey)
        }
    }
}

// MARK: - View Modifiers for Typography

// Modifier to apply AETHER typography roles
public struct AetherTitle: ViewModifier {
    public func body(content: Content) -> some View {
        content
            .font(EBGaramond.medium)
            .foregroundColor(.aetherWhite)
            .kerning(2)  // Slight tracking for capitals; available on iOS 15
    }
}

public struct AetherName: ViewModifier {
    public func body(content: Content) -> some View {
        content
            .font(Montserrat.bold)
            .foregroundColor(.aetherWhite)
    }
}

public struct AetherCaption: ViewModifier {
    public func body(content: Content) -> some View {
        content
            .font(Montserrat.regular)
            .foregroundColor(.aetherSilver)
    }
}

extension View {
    func aetherTitle() -> some View {
        modifier(AetherTitle())
    }

    func aetherName() -> some View {
        modifier(AetherName())
    }

    func aetherCaption() -> some View {
        modifier(AetherCaption())
    }
}
