// Ported from AETHER Android core.model.EqMath
// RBJ cookbook biquad digital filter coefficients, normalised: b0, b1, b2, a1, a2
// Used by the EqualiserEngine for all filter types: Peak, LowShelf, HighShelf, LowPass, HighPass

import Foundation

// MARK: - EqFilter (Swift equivalent of Android data class)
public enum EqShape: String, CaseIterable {
    case peak = "Peak"
    case lowShelf = "LowShelf"
    case highShelf = "HighShelf"
    case lowPass = "LowPass"
    case highPass = "HighPass"
}

public enum EqKind: String, CaseIterable {
    case tuning = "Tuning"
    case headphones = "Headphones"
    case imported = "Imported"
}

public struct EqFilter {
    public var shape: EqShape
    public var hz: Float          // Frequency in Hz
    public var gainDb: Float      // Gain in dB (default: 0)
    public var q: Float          // Quality factor (default: 0.707)

    public init(shape: EqShape, hz: Float, gainDb: Float = 0, q: Float = 0.707) {
        self.shape = shape
        self.hz = hz
        self.gainDb = gainDb
        self.q = q
    }
}

// MARK: - EqProfile (Swift equivalent of Android data class)
public struct EqProfile {
    public var id: String
    public var name: String
    public var kind: EqKind
    public var filters: [EqFilter]
    public var group: String?       // Headphone maker, optional
    public var detail: String?      // e.g. "AutoEq profile"

    // Whether it changes anything at all (has effective filters)
    public var shaping: Bool {
        filters.any { filter in
            filter.shape == .lowPass || filter.shape == .highPass || abs(filter.gainDb) >= 0.05
        }
    }

    public init(id: String, name: String, kind: EqKind, filters: [EqFilter], group: String? = nil, detail: String? = nil) {
        self.id = id
        self.name = name
        self.kind = kind
        self.filters = filters
        self.group = group
        self.detail = detail
    }
}

// MARK: - EqMath (Ported from Android EqMath object)
// All functions are static; ported RBJ cookbook biquad formulas exactly.

public enum EqMath {
    // Constants (port from Android: DrawnAt = 48_000.0, Lowest = 20.0, Highest = 20_000.0)
    private let DrawnAt = 48_000.0
    private let Lowest = 20.0
    private let Highest = 20_000.0

    // MARK: - Biquad Coefficients
    /// RBJ cookbook biquads, normalised: b0, b1, b2, a1, a2
    /// - Parameters:
    ///   - filter: EqFilter shape, frequency, gain, quality
    ///   - sampleRate: Frequency in Hz (default: 48000.0, port from Android DrawnAt)
    /// - Returns: [b0, b1, b2, a1, a2] normalised (a0 = 1)
    public static func coefficients(filter: EqFilter, sampleRate: Double = DrawnAt) -> [Double] {
        let w = 2 * .pi * filter.hz / sampleRate
        let c = cos(w)
        let alpha = sin(w) / (2 * filter.q)
        let a = pow(10, filter.gainDb / 40.0)
        let shelf = 2 * sqrt(a) * alpha

        var raw: [Double]

        if filter.shape == .peak {
            raw = [1 + alpha * a, -2 * c, 1 - alpha * a, 1 + alpha / a, -2 * c, 1 - alpha / a]
        } else if filter.shape == .lowShelf {
            raw = [
                a * ((a + 1) - (a - 1) * c + shelf),
                2 * a * ((a - 1) - (a + 1) * c),
                a * ((a + 1) - (a - 1) * c - shelf),
                (a + 1) + (a - 1) * c + shelf,
                -2 * ((a - 1) + (a + 1) * c),
                (a + 1) + (a - 1) * c - shelf
            ]
        } else if filter.shape == .highShelf {
            raw = [
                a * ((a + 1) + (a - 1) * c + shelf),
                -2 * a * ((a - 1) + (a + 1) * c),
                a * ((a + 1) + (a - 1) * c - shelf),
                (a + 1) - (a - 1) * c + shelf,
                2 * ((a - 1) - (a + 1) * c),
                (a + 1) - (a - 1) * c - shelf
            ]
        } else if filter.shape == .lowPass {
            raw = [(1 - c) / 2, 1 - c, (1 - c) / 2, 1 + alpha, -2 * c, 1 - alpha]
        } else { // .highPass
            raw = [(1 + c) / 2, -(1 + c), (1 + c) / 2, 1 + alpha, -2 * c, 1 - alpha]
        }

        // Normalise: a0 = raw[3], return 5 values [b0/a0, b1/a0, b2/a0, a1/a0, a2/a0]
        // Android returns 5 values [b0, b1, b2, a1, a2] after dividing by a0 (raw[3])
        let a0 = raw[3]
        return [raw[0] / a0, raw[1] / a0, raw[2] / a0, raw[4] / a0, raw[5] / a0]
    }

    // MARK: - Frequency Response in dB
    /// One biquad's gain at [hz], in dB
    /// - Parameters:
    ///   - coefficients: [b0, b1, b2, a1, a2] from EqMath.coefficients
    ///   - hz: Frequency to evaluate at
    ///   - sampleRate: Sample rate (default: 48000)
    /// - Returns: Gain in dB at that frequency
    public static func responseDb(coefficients: [Double], hz: Double, sampleRate: Double = DrawnAt) -> Double {
        let w = 2 * .pi * hz / sampleRate
        let cw = cos(w)
        let sw = sin(w)
        let c2w = cos(2 * w)
        let s2w = sin(2 * w)

        let numRe = coefficients[0] + coefficients[1] * cw + coefficients[2] * c2w
        let numIm = coefficients[1] * sw + coefficients[2] * s2w
        let denRe = 1 + coefficients[3] * cw + coefficients[4] * c2w
        let denIm = coefficients[3] * sw + coefficients[4] * s2w

        let ratio = (numRe * numRe + numIm * numIm) / max(denRe * denRe + denIm * denIm, 1e-12)
        return 10 * log10(ratio.coerceAtLeast(1e-12))
    }

    // MARK: - Usable Filters (port from Android usable())
    /// Filters usable at given sample rate: hz < fs * 0.45
    public static func usable(filters: [EqFilter], sampleRate: Double = DrawnAt) -> [EqFilter] {
        filters.filter { filter in
            filter.hz < sampleRate * 0.45
        }
    }

    // MARK: - Peak dB (port from Android peakDb())
    /// The cascade's highest gain, in dB, over what can be heard
    /// — what has to come off first, so a boost can't clip
    /// - Parameter filters: List of EqFilter
    /// - Parameter sampleRate: Sample rate (default: 48000)
    /// - Returns: Maximum gain in dB over what can be heard
    public static func peakDb(filters: [EqFilter], sampleRate: Double = DrawnAt) -> Double {
        let here = usable(filters: filters, sampleRate: sampleRate)
        guard !here.isEmpty() else { return 0.0 }

        let coeffs = here.map { coefficients(filter: $0, sampleRate: sampleRate) }
        let top = min(Highest, sampleRate * 0.49)

        // 128 points along logarithmic range from Lowest to top
        let points = (0..<128).map { i in
            Lowest * pow(top / Lowest, Double(i) / 127.0)
        }

        // Add filter Hz frequencies
        let filterHz = here.map { $0.hz }
        let allFreqs = points + filterHz

        // Compute sum of response dB at each frequency
        return allFreqs.map { freq in
            coeffs.map { responseDb(coefficients: $0, hz: freq, sampleRate: sampleRate) }.reduce(0, +)
        }.max() ?? 0.0
    }

    // MARK: - EQ Curve (port from Android curve())
    /// The curve in dB at [points] places, evenly along a logarithmic 20 Hz to 20 kHz
    /// - Parameter filters: List of EqFilter
    /// - Parameter points: Number of points (default: 4096, port from Android MostPoints)
    /// - Returns: [Float] of dB gains at each point
    public static func curve(filters: [EqFilter], points: Int = 4096) -> [Float] {
        let usableFilters = usable(filters: filters, sampleRate: DrawnAt)
        let c = usableFilters.map { coefficients(filter: $0, sampleRate: DrawnAt) }

        return (0..<points).map { i in
            let f = Lowest * pow(Highest / Lowest, Double(i) / Float(points - 1))
            return c.map { responseDb(coefficients: $0, hz: Float(f), sampleRate: DrawnAt) }.reduce(0, +).toFloat()
        }
    }

    // MARK: - Across (port from Android across())
    /// Where [hz] is along [curve]'s width, 0 to 1
    public static func across(hz: Float) -> Float {
        (log(hz / Lowest) / log(Highest / Lowest)).coerce(to: Float.self)
    }
}

// MARK: - Helper Extensions

// Helper Extension for Summation
internal extension Array where Element == Double {
    func sumOf(@noescape transform: (Element) -> Double) -> Double {
        self.reduce(0.0) { $0 + transform($1) }
    }
}

// Coerce helper (Swift doesn't have .coerceAtLeast; use max)
internal extension Comparable {
    var coerceAtLeast: (Self) -> Self { max(self, _) }
}

// Float Extension for coerceIn (port from Android)
extension Float {
    /// Clamp to [min, max] range (like Android coerceIn)
    func clamp(_ min: Float, _ max: Float) -> Float {
        Swift.min(Swift.max(self, min), max)
    }
}