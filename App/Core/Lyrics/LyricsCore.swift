import Foundation

/// Provider-independent lyrics model. Providers can supply line, word, or syllable timing.
public struct AetherLyricSyllable: Identifiable, Hashable {
    public let id = UUID()
    public let startMs: Int
    public let endMs: Int
    public let startCharacter: Int
    public let endCharacter: Int

    public init(startMs: Int, endMs: Int, startCharacter: Int, endCharacter: Int) {
        self.startMs = startMs
        self.endMs = endMs
        self.startCharacter = startCharacter
        self.endCharacter = endCharacter
    }
}

public struct AetherLyricWord: Identifiable, Hashable {
    public let id = UUID()
    public let text: String
    public let startMs: Int
    public let endMs: Int
    public let syllables: [AetherLyricSyllable]

    public init(text: String, startMs: Int, endMs: Int, syllables: [AetherLyricSyllable] = []) {
        self.text = text
        self.startMs = startMs
        self.endMs = max(startMs + 1, endMs)
        self.syllables = syllables
    }

    public func progress(at positionMs: Int) -> Double {
        guard endMs > startMs else { return positionMs >= endMs ? 1 : 0 }
        return min(1, max(0, Double(positionMs - startMs) / Double(endMs - startMs)))
    }
}

public struct AetherLyricLine: Identifiable, Hashable {
    public let id = UUID()
    public let text: String
    public let startMs: Int
    public let endMs: Int
    public let words: [AetherLyricWord]
    public let isBackground: Bool

    public init(text: String, startMs: Int, endMs: Int? = nil, words: [AetherLyricWord] = [], isBackground: Bool = false) {
        self.text = text
        self.startMs = startMs
        self.endMs = max(startMs + 1, endMs ?? startMs + 4000)
        self.words = words
        self.isBackground = isBackground
    }

    public func activeWord(at positionMs: Int) -> Int? {
        words.lastIndex(where: { $0.startMs <= positionMs })
    }

    public func isActive(at positionMs: Int) -> Bool {
        positionMs >= startMs && positionMs <= endMs
    }
}

public enum AetherLyricsMode: String, CaseIterable, Identifiable {
    case verse = "Verse"
    case constellations = "Constellations"
    case line = "Line"

    public var id: String { rawValue }
}

public enum AetherLyricsParser {
    /// Parses standard LRC and enhanced LRC (`[mm:ss.xx]<mm:ss.xx>word`) text.
    public static func parseLRC(_ source: String) -> [AetherLyricLine] {
        var parsed: [(Int, String, [AetherLyricWord])] = []
        let linePattern = try? NSRegularExpression(pattern: #"\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\](.*)"#)
        let wordPattern = try? NSRegularExpression(pattern: #"<(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?>([^<]*)"#)

        for rawLine in source.components(separatedBy: .newlines) {
            guard let match = linePattern?.firstMatch(in: rawLine, range: NSRange(rawLine.startIndex..., in: rawLine)),
                  let minute = Int(rawLine.substring(with: match.range(at: 1))),
                  let second = Int(rawLine.substring(with: match.range(at: 2))) else { continue }
            let fraction = match.range(at: 3).location == NSNotFound ? 0 : Int(rawLine.substring(with: match.range(at: 3))) ?? 0
            let multiplier = fraction < 100 ? 10 : 1
            let start = minute * 60_000 + second * 1000 + fraction * multiplier
            let text = rawLine.substring(with: match.range(at: 4)).trimmingCharacters(in: .whitespaces)
            var words: [AetherLyricWord] = []
            if let wordPattern {
                let matches = wordPattern.matches(in: text, range: NSRange(text.startIndex..., in: text))
                for (index, wordMatch) in matches.enumerated() {
                    let wordStart = parseTimestamp(text, wordMatch, minuteIndex: 1, secondIndex: 2, fractionIndex: 3) ?? start
                    let nextStart = index + 1 < matches.count
                        ? parseTimestamp(text, matches[index + 1], minuteIndex: 1, secondIndex: 2, fractionIndex: 3)
                        : nil
                    let wordText = text.substring(with: wordMatch.range(at: 4)).trimmingCharacters(in: .whitespaces)
                    if !wordText.isEmpty { words.append(AetherLyricWord(text: wordText, startMs: wordStart, endMs: nextStart ?? wordStart + 600)) }
                }
            }
            parsed.append((start, words.isEmpty ? text : words.map(\.text).joined(separator: " "), words))
        }

        parsed.sort { $0.0 < $1.0 }
        return parsed.enumerated().map { index, item in
            let next = parsed.indices.contains(index + 1) ? parsed[index + 1].0 : item.0 + 4000
            let words = item.2.enumerated().map { wordIndex, word in
                let end = wordIndex + 1 < item.2.count ? item.2[wordIndex + 1].startMs : next
                return AetherLyricWord(text: word.text, startMs: word.startMs, endMs: end, syllables: word.syllables)
            }
            return AetherLyricLine(text: item.1, startMs: item.0, endMs: next, words: words)
        }
    }

    private static func parseTimestamp(_ text: String, _ match: NSTextCheckingResult, minuteIndex: Int, secondIndex: Int, fractionIndex: Int) -> Int? {
        guard let minute = Int(text.substring(with: match.range(at: minuteIndex))),
              let second = Int(text.substring(with: match.range(at: secondIndex))) else { return nil }
        let fraction = match.range(at: fractionIndex).location == NSNotFound ? 0 : Int(text.substring(with: match.range(at: fractionIndex))) ?? 0
        return minute * 60_000 + second * 1000 + fraction * (fraction < 100 ? 10 : 1)
    }
}

private extension String {
    func substring(with range: NSRange) -> String {
        guard let swiftRange = Range(range, in: self) else { return "" }
        return String(self[swiftRange])
    }
}
