import Foundation

public struct EqFilterImport {
    public var shape: EqShape
    public var hz: Float
    public var gainDb: Float
    public var q: Float

    public init(shape: EqShape, hz: Float, gainDb: Float, q: Float) {
        self.shape = shape
        self.hz = hz
        self.gainDb = gainDb
        self.q = q
    }
}

public enum EqShapeImport: String, CaseIterable {
    case peak = "Peak"
    case lowShelf = "LowShelf"
    case highShelf = "HighShelf"
    case lowPass = "LowPass"
    case highPass = "HighPass"

    init?(token: String) {
        switch token.uppercased() {
        case "PK", "PEQ", "PEAK", "PEAKING": self = .peak
        case "LSC", "LS", "LSQ", "LOWSHELF": self = .lowShelf
        case "HSC", "HS", "HSQ", "HIGHSHELF": self = .highShelf
        case "LP", "LPQ", "LOWPASS": self = .lowPass
        case "HP", "HPQ", "HIGHPASS": self = .highPass
        default: return nil
        }
    }

    var eqShape: EqShape {
        switch self {
        case .peak: return .peak
        case .lowShelf: return .lowShelf
        case .highShelf: return .highShelf
        case .lowPass: return .lowPass
        case .highPass: return .highPass
        }
    }
}

public enum EqKindImport: String, CaseIterable {
    case tuning = "Tuning"
    case headphones = "Headphones"
    case imported = "Imported"
}

public struct EqProfileImport {
    public var id: String
    public var name: String
    public var kind: EqKindImport
    public var filters: [EqFilterImport]
    public var group: String?
    public var detail: String?

    public var shaping: Bool {
        filters.contains { $0.shape == .lowPass || $0.shape == .highPass || abs($0.gainDb) >= 0.05 }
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

public enum EqText {
    private static let maximumFilters = 32
    private static let maximumTextLength = 512 * 1024
    private static let maximumPoints = 4096

    public static func parse(text: String) -> [EqFilterImport]? {
        guard text.utf8.count <= maximumTextLength else { return nil }

        var filters: [EqFilterImport] = []
        var graphicPoints: [(hz: Float, gainDb: Float)] = []

        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { continue }

            if line.range(of: "^GraphicEQ\\s*:", options: [.regularExpression, .caseInsensitive]) != nil {
                if let colon = line.firstIndex(of: ":") {
                    graphicPoints = parseGraphicPoints(String(line[line.index(after: colon)...]))
                }
            } else if line.range(of: "^Filter\\s*\\d*\\s*:", options: [.regularExpression, .caseInsensitive]) != nil,
                      filters.count < maximumFilters,
                      let filter = parseFilter(line) {
                filters.append(filter)
            }
        }

        if !filters.isEmpty { return filters }
        return graphicPoints.count >= 2 ? fitGraphicPoints(graphicPoints) : nil
    }

    private static func parseFilter(_ line: String) -> EqFilterImport? {
        guard let heading = captureGroups(in: line, pattern: "(?i)^filter\\s*\\d*\\s*:\\s*(on|off)\\s+([a-z]+)") else { return nil }
        guard heading[0].lowercased() != "off", let shape = EqShapeImport(token: heading[1]) else { return nil }
        guard let frequency = captureGroups(in: line, pattern: "(?i)\\bfc\\s+([0-9]+(?:[.,][0-9]+)?)\\s*(k?)hz") else { return nil }
        guard let gain = captureGroups(in: line, pattern: "(?i)\\bgain\\s+([-+]?[0-9]+(?:[.,][0-9]+)?)\\s*db") else { return nil }

        let number: (String) -> Float = { Float($0.replacingOccurrences(of: ",", with: ".")) ?? 0 }
        let frequencyValue = number(frequency[0]) * (frequency[1].isEmpty ? 1 : 1000)
        let gainValue = number(gain[0])
        let qValue = captureGroups(in: line, pattern: "(?i)\\bq\\s+([0-9]+(?:[.,][0-9]+)?)").map { number($0[0]) } ?? (shape == .peak ? 1.41 : 0.707)

        return EqFilterImport(
            shape: shape.eqShape,
            hz: min(max(frequencyValue, 10), 24_000),
            gainDb: min(max(gainValue, -24), 24),
            q: min(max(qValue, 0.05), 30)
        )
    }

    private static func parseGraphicPoints(_ text: String) -> [(hz: Float, gainDb: Float)] {
        let pairs = text.split(separator: ";", omittingEmptySubsequences: true).prefix(maximumPoints)
        var result: [(hz: Float, gainDb: Float)] = []
        for pair in pairs {
            let values = pair.split(whereSeparator: { $0.isWhitespace })
            guard values.count >= 2, let hz = Float(values[0]), let gain = Float(values[1]), hz > 0 else { continue }
            result.append((hz, min(max(gain, -40), 40)))
        }
        return result.sorted { $0.hz < $1.hz }
    }

    private static func fitGraphicPoints(_ points: [(hz: Float, gainDb: Float)]) -> [EqFilterImport] {
        let centres: [Float] = (0..<20).map { index in
            Float(25.0 * pow(16_000.0 / 25.0, Double(index) / 19.0))
        }
        let reference = interpolatedGain(at: 1_000, points: points)
        return centres.map { centre in
            EqFilterImport(shape: .peak, hz: centre, gainDb: min(max(interpolatedGain(at: centre, points: points) - reference, -24), 24), q: 2.0)
        }
    }

    private static func interpolatedGain(at frequency: Float, points: [(hz: Float, gainDb: Float)]) -> Float {
        guard let first = points.first else { return 0 }
        if frequency <= first.hz { return first.gainDb }
        for index in 1..<points.count where frequency <= points[index].hz {
            let left = points[index - 1]
            let right = points[index]
            let ratio = log(Double(frequency / left.hz)) / log(Double(right.hz / left.hz))
            return left.gainDb + (right.gainDb - left.gainDb) * Float(ratio)
        }
        return points.last?.gainDb ?? 0
    }

    private static func captureGroups(in string: String, pattern: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: string, range: NSRange(string.startIndex..<string.endIndex, in: string)) else { return nil }
        return (1..<match.numberOfRanges).map { index in
            let range = match.range(at: index)
            guard range.location != NSNotFound, let swiftRange = Range(range, in: string) else { return "" }
            return String(string[swiftRange])
        }
    }
}
