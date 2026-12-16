// Ported from AETHER Android core.model.EqTunings
// Plain curves, each one idea. Valve: Flat, Bass, Warm, Vocal, Bright, Loud, Soft

import Foundation

// MARK: - EqFilter typealias for this module
public typealias EqFilter = EQMath.EqFilter

// MARK: - EqKind typealias for this module
public typealias EqKind = EQMath.EqKind

// MARK: - EqShape typealias for this module
public typealias EqShape = EQMath.EqShape

// MARK: - EqProfile typealias for this module
public typealias EqProfile = EQMath.EqProfile

// MARK: - EqTunings (port from Android object)
public enum EqTunings {
    // MARK: - Flat tuning
    /// The music as it was mastered
    case flat

    // MARK: - Preset tunings (port from Android EqTunings object)
    // Each tuning is an EqProfile with id, name, kind, filters, optional detail

    /// Flat tuning (no change)
    public static let flat = EqProfile(
        id: "tuning:flat",
        name: "Flat",
        kind: .tuning,
        filters: []  // No filters = flat pass-through
    )

    /// Bass tuning: weight underneath, nothing else moved
    public static let bass = EqProfile(
        id: "tuning:bass",
        name: "Bass",
        kind: .tuning,
        filters: [
            EqFilter(shape: .lowShelf, hz: 120, gainDb: 6, q: 0.7)
        ]
    )

    /// Warm tuning: fuller body and softer top
    public static let warm = EqProfile(
        id: "tuning:warm",
        name: "Warm",
        kind: .tuning,
        filters: [
            EqFilter(shape: .lowShelf, hz: 180, gainDb: 2.5, q: 0.7),
            EqFilter(shape: .highShelf, hz: 7_000, gainDb: -3, q: 1.0)
        ]
    )

    /// Vocal tuning: voices brought forward
    public static let vocal = EqProfile(
        id: "tuning:vocal",
        name: "Vocal",
        kind: .tuning,
        filters: [
            EqFilter(shape: .lowShelf, hz: 90, gainDb: -2, q: 1.0),
            EqFilter(shape: .peak, hz: 350, gainDb: -1.5, q: 1.0),
            EqFilter(shape: .peak, hz: 2_800, gainDb: 3.5, q: 0.9),
            EqFilter(shape: .peak, hz: 8_000, gainDb: 1.0, q: 1.0)
        ]
    )

    /// Bright tuning: more air and detail
    public static let bright = EqProfile(
        id: "tuning:bright",
        name: "Bright",
        kind: .tuning,
        filters: [
            EqFilter(shape: .peak, hz: 250, gainDb: -1, q: 1.0),
            EqFilter(shape: .highShelf, hz: 5_500, gainDb: 4.5, q: 1.0)
        ]
    )

    /// Loud tuning: for listening in a quiet room
    public static let loud = EqProfile(
        id: "tuning:loud",
        name: "Loud",
        kind: .tuning,
        filters: [
            EqFilter(shape: .lowShelf, hz: 90, gainDb: 5, q: 0.7),
            EqFilter(shape: .peak, hz: 1_000, gainDb: -2, q: 0.7),
            EqFilter(shape: .highShelf, hz: 9_000, gainDb: 4, q: 1.0)
        ]
    )

    /// Soft tuning: easier on the ears
    public static let soft = EqProfile(
        id: "tuning:soft",
        name: "Late night",
        kind: .tuning,
        filters: [
            EqFilter(shape: .lowShelf, hz: 80, gainDb: -2.5, q: 1.0),
            EqFilter(shape: .peak, hz: 3_200, gainDb: -2.5, q: 1.0),
            EqFilter(shape: .highShelf, hz: 9_000, gainDb: -2, q: 1.0)
        ]
    )

    // MARK: - All presets (ordered list)
    public static let allPresets = [
        flat,
        bass,
        warm,
        vocal,
        bright,
        loud,
        soft
    ]

    // MARK: - Find preset by name
    /// Find tuning preset by its name string
    /// - Parameter name: The name of the preset (e.g., "Bass", "Vocal")
    /// - Returns: The matching EqProfile, or nil if not found
    public static func preset(name: String) -> EqProfile? {
        allPresets.first { $0.name.lowercased() == name.lowercased() }
    }

    // MARK: - All kind (for EQKind enumeration)
    /// All presets as EqKind.tuning profiles
    public static var allKinds: [EqProfile] {
        allPresets.map { .tuning($0) }
    }
}

// MARK: - EQKind extension (port from Android EqKind enum)
public enum EqKind: String, CaseIterable {
    case tuning = "Tuning"
    case headphones = "Headphones"
    case imported = "Imported"

    /// All built-in tuning profiles
    public static var tunings: [EqProfile] {
        EqTunings.allPresets
    }

    /// All headphone profiles (39 models + import support)
    public static var headphoneProfiles: [EqProfile] {
        // Would be populated from eq_headphones.json import
        []  // Placeholder; loaded at runtime from asset catalog
    }

    /// All imported profiles (from AutoEq, Peace, Wavelet, etc.)
    public static var importedProfiles: [EqProfile] {
        // Would be loaded from EqText.parse() results
        []  // Placeholder; parsed from external EQ text files
    }
}

// MARK: - EqKind extension for profile lookup
extension EqKind {
    /// Find profile by name within this kind
    /// - Parameter name: Profile name string
    /// - Returns: Matching EqProfile, or nil
    public func profile(named name: String) -> EqProfile? {
        switch self {
        case .tuning:
            return EqTunings.preset(name: name)
        case .headphones:
            // Would return from eq_headphones.json
            return nil
        case .imported:
            // Would be parsed from EqText
            return nil
        }
    }
}