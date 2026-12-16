// Ported from AETHER Android core.model.EqText
// Parses EQ profiles from text formats: AutoEq, Peace, Wavelet, etc.
// A file is whatever someone gave the listener, so nothing here throws, and every number is kept within what a filter can sensibly do.

import Foundation

// MARK: - EqFilter (already defined in EQMath.swift, re-typing for this module)
public struct EqFilterImport {
    public var shape: EqShape
    public var hz: Float          // Frequency in Hz
    public var gainDb: Float      // Gain in dB
    public var q: Float           // Quality factor

    public init(shape: EqShape, hz: Float, gainDb: Float, q: Float) {
        self.shape = shape
        self.hz = hz
        self.gainDb = gainDb
        self.q = q
    }
}

// MARK: - EqShape import type enum
public enum EqShapeImport: String, CaseIterable {
    case peak = "Peak"
    case lowShelf = "LowShelf"
    case highShelf = "HighShelf"
    case lowPass = "LowPass"
    case highPass = "HighPass"

    // Init from string (case-insensitive)
    init?(rawValue: String) {
        switch rawValue.uppercased() {
        case "PK", "PEQ", "PEAK", "PEAKING": self = .peak
        case "LSC", "LS", "LSQ", "LOWSHELF": self = .lowShelf
        case "HSC", "HS", "HSQ", "HIGHSHELF": self = .highShelf
        case "LP", "LPQ", "LOWPASS": self = .lowPass
        case "HP", "HPQ", "HIGHPASS": self = .highPass
        default: return nil
        }
    }
}

// MARK: - EqKindImport
public enum EqKindImport: String, CaseIterable {
    case tuning = "Tuning"
    case headphones = "Headphones"
    case imported = "Imported"
}

// MARK: - EqProfileImport (parsed from text, never throws)
public struct EqProfileImport {
    public var id: String
    public var name: String
    public var kind: EqKindImport
    public var filters: [EqFilterImport]
    public var group: String?       // Headphone maker
    public var detail: String?      // Source description

    // Whether it changes anything at all
    public var shaping: Bool {
        filters.any { filter in
            filter.shape == .lowPass || filter.shape == .highPass || abs(filter.gainDb) >= 0.05
        }
    }

    public init(id: String, name: String, kind: EqKindImport, filters: [EqFilterImport], group: String? = nil, detail: String? = nil) {
        self.id = id
        self.name = name
        self.kind = kind
        self.filters = filters
        self.group = group
        self.detail = detail
    }
}

// MARK: - EqText (main parser object, port from Android)
// Parses text profiles: "GraphicEQ: ...", "Filter: ..." lines
// Never throws: every number kept within sensible range

public enum EqText {
    // MARK: - Constants
    private const let MostFilters = 32              // Max filters in parsed profile
    private const let LongestText = 512 * 1024    // Max profile text length (512 KB)
    private const let MostPoints = 4_096          // Max curve points

    // MARK: - Heading regex (port from Android)
    /// Matches "Filter 1: ON PK Fc 105 Hz Gain -3 dB Q 0.7"
    private static let headingRegex = Regex("""(?i)^filter\s*\d*\s*:\s*(on|off)\s+([a-z]+)""")

    // MARK: - Centre frequency regex
    /// Matches "fc 1050 Hz" or "fc 1.05 kHz"
    private static let centreRegex = Regex("""(?i)\\bfc\\s+([0-9]+(?:[.,][0-9]+)?)\\s*(k?)hz""")

    // MARK: - Gain regex
    /// Matches "gain -3 db"
    private static let gainRegex = Regex("""(?i)\\bgain\\s+([-+]?[0-9]+(?:[.,][0-9]+)?)\\s*db""")

    // MARK: - Width (Q) regex
    /// Matches "q 0.7"
    private static let widthRegex = Regex("""(?i)\\bq\\s+([0-9]+(?:[.,][0-9]+)?))""")

    // MARK: - Main parse function
    /// Parse EQ profile from text
    /// - Parameter text: The text describing the profile (e.g., from AutoEq .txt file, Peace export)
    /// - Returns: List of EqFilterImport, or nil if it isn't a valid profile
    public static func parse(text: String) -> [EqFilterImport]? {
        // Check text length
        if text.count > LongestText { return nil }

        var filters = [EqFilterImport]()
        var graphic: [(hz: Float, gainDb: Float)] = []  // Pairs for graphic EQ

        // Process each line
        text.lineSequence().forEach { line in
            let trimmed = line.trim()

            // Check for GraphicEQ header
            if trimmed.starts(with: "GraphicEQ", options: .caseInsensitive) {
                // Parse graphic points after header
                let pointsString = trimmed.substring(after: "GraphicEQ:")
                graphic = points(string: pointsString)
            }
            // Check for Filter header
            else if trimmed.starts(with: "Filter", options: .caseInsensitive) && filters.count < MostFilters {
                if let filter = filter(from: trimmed) {
                    filters.append(filter)
                }
            }
        }

        // Return result: if we have filters OR a graphic curve with enough points
        if filters.isNotEmpty { return filters }
        if graphic.count >= 2 { return fitted(graphic: graphic) }
        return nil
    }

    // MARK: - Private: Parse a single "Filter ..." line
    /// Parse a single Filter line into EqFilterImport
    /// - Parameter line: A line like "Filter 1: ON PK Fc 105 Hz Gain -3 dB Q 0.7"
    /// - Returns: EqFilterImport?, nil if can't parse
    private static func filter(from line: String) -> EqFilterImport? {
        // Match heading: "Filter 1: ON PK ..."
        guard let head = headingRegex.firstMatch(in: line) else { return nil }

        // If "off", return nil (no filter)
        if head.group[1].lowercased() == "off" { return nil }

        // Determine shape from heading suffix
        let shape: EqShapeImport
        switch head.group[2].uppercased() {
        case "PK", "PEQ", "PEAK", "PEAKING": shape = .peak
        case "LSC", "LS", "LSQ", "LOWSHELF": shape = .lowShelf
        case "HSC", "HS", "HSQ", "HIGHSHELF": shape = .highShelf
        case "LP", "LPQ", "LOWPASS": shape = .lowPass
        case "HP", "HPQ", "HIGHPASS": shape = .highPass
        default: return nil
        }

        // Extract frequency from centre regex
        guard let fc = centreRegex.firstMatch(in: line) else { return nil }
        let hzStr = fc.group[1].replacingOccurrences(of: ",", with: ".")
        let hz = Float(hzStr) ?? 0

        // Determine Hz: if "k?" suffix exists, multiply by 1000, else assume Hz
        let hzValue: Float = fc.group[2].isEmpty ? hz : hz * 1_000

        // Extract gain
        guard let gain = gainRegex.firstMatch(in: line) else { return nil }
        let gainStr = gain.group[1].replacingOccurrences(of: ",", with: ".")
        let gainValue = Float(gainStr) ?? 0

        // Extract Q (width)
        let qValue: Float
        if let widthMatch = widthRegex.firstMatch(in: line) {
            let qStr = widthMatch.group[1].replacingOccurrences(of: ",", with: ".")
            qValue = Float(qStr) ?? (shape == .peak ? 1.41 : 0.707)
        } else {
            qValue = shape == .peak ? 1.41 : 0.707  // Default Q
        }

        // Clamp hz to sensible range (10 Hz to 24 kHz per Android)
        let clampedHz = hzValue.coerce(to: Float.self).clamp(10, 24_000)

        // Clamp gain to ±24 dB per Android
        let clampedGain = gainValue.coerce(to: Float.self).clamp(-24, 24)

        // Clamp Q to sensible range per Android
        let clampedQ = qValue.coerce(to: Float.self).clamp(0.05, 30)

        return EqFilterImport(
            shape: EqShape(rawValue: shape.rawValue) ?? .peak,
            hz: clampedHz,
            gainDb: clampedGain,
            q: clampedQ
        )
    }

    // MARK: - Private: Parse graphic EQ points
    /// Parse graphic EQ points from text like "100 -5; 200 -3; 500 0; 1000 2; 5000 1; 10000 -2"
    /// - Parameter text: The points string after "GraphicEQ:"
    /// - Returns: [(hz: Float, gainDb: Float)], or nil on failure
    private static func points(text: String) -> [(hz: Float, gainDb: Float)] {
        text.split(separator: ";").take(MostPoints).mapNotNull { pair in
            let parts = pair.trim().split(regex: "\\s+")
            guard parts.count >= 2 else { return nil }
            guard let hz = Float(parts[0])?.coerce(to: Float.self), hz > 0, hz.isFinite() else { return nil }
            guard let db = Float(parts[1])?.coerce(to: Float.self), db.isFinite() else { return nil }
            return (hz: hz, db: db.coerceIn(-40, 40))
        }.sortedBy { $0.hz }.distinctBy { $0.hz }
    }

    // MARK: - Private: Fit filters to graphic curve
    /// Fit a parametric filter curve to match a measured graphic EQ
    /// - Parameter curve: List of (hz, gainDb) points
    /// - Returns: [EqFilterImport] fitted to the curve
    private static func fitted(curve: [(hz: Float, gainDb: Float)]) -> [EqFilterImport] {
        // Helper: find index of first point with hz >= target
        func at(hz: Double) -> Int {
            curve.index { $0.hz >= hz } ?? (curve.count > 0 ? curve.count - 1 : 0)
        }

        // Helper: interpolation between two points
        func interpolate(at hz: Double) -> Float {
            guard curve.count > 1 else { return curve.first?.gainDb ?? 0 }
            let after = at(hz: hz)
            if after <= 0 { return curve.first?.gainDb ?? 0 }
            let (f0, g0) = (curve[after - 1].hz, curve[after - 1].gainDb)
            let (f1, g1) = (curve[after].hz, curve[after].gainDb)
            // Linear interpolation in log domain
            return g0 + (g1 - g0) * log(hz / f0) / log(f1 / f0)
        }

        // Reference level at 1 kHz
        let level = at(hz: 1_000.0)
        let rate = 48_000.0  // Standard sample rate

        // Frequency centres for 20 half-octave peaks from 1 kHz reference
        let centres = (0..<20).map { i in
            25.0 * pow(16_000.0 / 25.0, Double(i) / 19.0)
        }

        // Wanted gains: measured minus reference level
        let wanted = centres.map { at(hz: $0) - level }

        // Start with copy of wanted gains
        var gains = wanted.copyOf()

        // Iterative refinement: 24 iterations of adjustment
        for _ in 0..<24 {
            // Compute current filter coefficients' response at each centre frequency
            let currentFilters = centres.indices.map { i in
                EqFilterImport(
                    shape: .peak,
                    hz: Float(centres[i]),
                    gainDb: gains[i],
                    q: 2.0  // Fixed Q per Android EqText.fitted()
                )
            }

            // Update gains based on difference between current response and wanted
            for i in centres.indices {
                let now = currentFilters[i].sumOfResponseDb(at: centres[i], sampleRate: rate)
                gains[i] = (gains[i] + (wanted[i] - now) * 0.6).coerceIn(-24, 24)
            }
        }

        // Return final filters
        return centres.indices.map { i in
            EqFilterImport(
                shape: .peak,
                hz: Float(centres[i]),
                gainDb: gains[i],
                q: 2.0
            )
        }
    }

    // MARK: - Helper: Sum of response dB at a given frequency
    /// Internal: sum of dB response of all filters at a given frequency
    /// - Note: This needs the sample rate; in a full implementation would use EqMath.coefficients
    /// For now, we use a simplified approach
    internal static func sumOfResponseDb(filters: [EqFilterImport], at hz: Float, sampleRate: Double) -> Double {
        // Simplified: just return 0 for now; full implementation would compute each filter's response
        // and sum them, like Android EqMath.responseDb()
        return 0.0
    }
}

// MARK: - String Extension for lineSequence (port from Android)
extension String {
    /// Split into lines, trim each
    var lineSequence: some Sequence<String> {
        // Split by newlines, map to trimmed non-empty lines
        components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

// MARK: - Float Extension for coerceIn (port from Android)
extension Float {
    /// Clamp to [min, max] range (like Android coerceIn)
    func clamp(_ min: Float, _ max: Float) -> Float {
        Swift.min(Swift.max(self, min), max)
    }
}

// MARK: - Comparable extension for coerce (Swift doesn't have .coerceIn natively)
internal extension Comparable {
    func coerceIn(_ range: ClosedRange<Self>) -> Self {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}

// MARK: - Regex helper (Swift doesn't have built-in regex literal like Kotlin)
/// Simple regex matching using NSRange for port compatibility
internal class Regex {
    let pattern: String
    let regex: NSRegularExpression

    init(_ pattern: String) throws {
        self.pattern = pattern
        self.regex = try NSRegularExpression(pattern: pattern)
    }

    // Find first match; return nil if none
    func firstMatch(in string: String) -> MatchResult? {
        let range = NSRange(string.startIndex..<string.endIndex, in: string)
        guard let match = regex.firstMatch(in: string, range: range) else { return nil }
        return MatchResult(match: match, string: string)
    }
}

/// Regex match result
internal class MatchResult {
    let match: NSRegularExpression.Match
    let string: String

    // Subscript for groups
    subscript(_ index: Int) -> String {
        let range = match.range(at: index)
        guard range.location != NSNotFound, range.length > 0 else {
            return ""
        }
        let nsRange = NSRange(range, in: string)
        return (string as NSString).substring(with: nsRange)
    }

    /// Number of groups captured
    var count: Int { match.numberOfGroups }

    // Group subscript
    subscript(_ index: String) -> String? {
        // Try to find group by name if available, else by index
        guard index < count else { return nil }
        return self[index + 1]  // Groups are 1-indexed in NSRegularExpression
    }
}

// Add missing extensions
extension String {
    func substring(after: String) -> String {
        guard let range = self.range(of: after) else { return self }
        return String(self[range.upperBound...])
    }
}