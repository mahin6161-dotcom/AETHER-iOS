import SwiftUI

/// Synchronized lyrics renderer ported from Android's Verse, Constellations, and Line themes.
public struct LyricsView: View {
    public let lines: [AetherLyricLine]
    @Binding public var positionMs: Int
    @AppStorage("aether.lyrics.mode") private var modeRaw = AetherLyricsMode.verse.rawValue
    @AppStorage("aether.lyrics.romanise") private var romanise = false

    public init(lines: [AetherLyricLine], positionMs: Binding<Int>) {
        self.lines = lines
        self._positionMs = positionMs
    }

    private var mode: AetherLyricsMode {
        get { AetherLyricsMode(rawValue: modeRaw) ?? .verse }
        set { modeRaw = newValue.rawValue }
    }

    public var body: some View {
        VStack(spacing: 12) {
            Picker("Lyrics style", selection: Binding(get: { mode }, set: { mode = $0 })) {
                ForEach(AetherLyricsMode.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            Group {
                switch mode {
                case .verse: VerseLyrics(lines: lines, positionMs: positionMs, romanise: romanise)
                case .constellations: ConstellationLyrics(lines: lines, positionMs: positionMs, romanise: romanise)
                case .line: ContinuousLineLyrics(lines: lines, positionMs: positionMs)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: mode)

            Toggle("Romanise supported scripts", isOn: $romanise)
                .font(.caption)
                .foregroundColor(.aetherSilver)
                .padding(.horizontal)
        }
        .foregroundColor(.aetherWhite)
        .background(Color.aetherBlack)
    }
}

private struct VerseLyrics: View {
    let lines: [AetherLyricLine]
    let positionMs: Int
    let romanise: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 22) {
                    ForEach(lines) { line in
                        lyricLine(line)
                            .id(line.id)
                            .opacity(line.isActive(at: positionMs) ? 1 : 0.42)
                            .blur(radius: line.isActive(at: positionMs) ? 0 : 0.8)
                            .scaleEffect(line.isActive(at: positionMs) ? 1 : 0.97, anchor: .leading)
                            .animation(.spring(response: 0.42, dampingFraction: 0.86), value: line.isActive(at: positionMs))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 80)
            }
            .onChange(of: activeLine?.id) { id in
                guard let id else { return }
                withAnimation(.spring(response: 0.55, dampingFraction: 0.88)) { proxy.scrollTo(id, anchor: .center) }
            }
        }
    }

    private var activeLine: AetherLyricLine? { lines.last(where: { $0.startMs <= positionMs }) }

    @ViewBuilder private func lyricLine(_ line: AetherLyricLine) -> some View {
        if line.words.isEmpty {
            Text(romanise ? Romaniser.romanise(line.text) : line.text)
                .font(.system(size: line.isActive(at: positionMs) ? 27 : 22, weight: .semibold, design: .rounded))
        } else {
            FlowWords(words: line.words, positionMs: positionMs, romanise: romanise)
        }
    }
}

private struct FlowWords: View {
    let words: [AetherLyricWord]
    let positionMs: Int
    let romanise: Bool

    var body: some View {
        HStack(spacing: 7) {
            ForEach(words) { word in
                let progress = word.progress(at: positionMs)
                Text(romanise ? Romaniser.romanise(word.text) : word.text)
                    .font(.system(size: 27, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.32 + 0.68 * progress))
                    .shadow(color: .white.opacity(progress * 0.62), radius: progress > 0 && progress < 1 ? 6 : 1)
                    .offset(y: progress > 0 && progress < 1 ? -4 : 0)
                    .scaleEffect(1 + (progress > 0 && progress < 1 ? 0.035 : 0))
                    .animation(.easeOut(duration: 0.12), value: progress)
            }
        }
    }
}

private struct ConstellationLyrics: View {
    let lines: [AetherLyricLine]
    let positionMs: Int
    let romanise: Bool

    var body: some View {
        Canvas { context, size in
            let stars = lines.flatMap { line in line.words.enumerated().map { (line, $0.offset, $0.element) } }
            for (index, item) in stars.enumerated() {
                let x = CGFloat((index * 83) % max(Int(size.width), 1))
                let y = CGFloat((index * 47) % max(Int(size.height), 1))
                let progress = item.2.progress(at: positionMs)
                if index > 0 {
                    let previousX = CGFloat(((index - 1) * 83) % max(Int(size.width), 1))
                    let previousY = CGFloat(((index - 1) * 47) % max(Int(size.height), 1))
                    var path = Path()
                    path.move(to: CGPoint(x: previousX, y: previousY))
                    path.addLine(to: CGPoint(x: x, y: y))
                    context.stroke(path, with: .color(.white.opacity(0.1)), lineWidth: 1)
                }
                let glow = 3 + 16 * progress
                context.fill(Path(ellipseIn: CGRect(x: x - glow, y: y - glow, width: glow * 2, height: glow * 2)), with: .color(.white.opacity(0.08 + progress * 0.2)))
                context.fill(Path(ellipseIn: CGRect(x: x - 3, y: y - 3, width: 6, height: 6)), with: .color(.white.opacity(0.35 + progress * 0.65)))
                context.draw(Text(romanise ? Romaniser.romanise(item.2.text) : item.2.text).font(.caption2), at: CGPoint(x: x, y: y + 15))
            }
        }
        .overlay(alignment: .bottom) { Text("Constellations").font(.caption).foregroundColor(.aetherSilver) }
        .padding(20)
    }
}

private struct ContinuousLineLyrics: View {
    let lines: [AetherLyricLine]
    let positionMs: Int

    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                let text = lines.map(\.text).joined(separator: "  ·  ")
                let shown = min(text.count, max(0, Int(Double(text.count) * completion)))
                let value = String(text.prefix(shown))
                context.draw(Text(value).font(.system(size: 19, weight: .medium, design: .monospaced)), in: CGRect(x: 20, y: size.height / 2 - 20, width: size.width - 40, height: 80))
                var path = Path()
                path.move(to: CGPoint(x: 20, y: size.height / 2 + 18))
                path.addLine(to: CGPoint(x: max(20, size.width * CGFloat(completion)), y: size.height / 2 + 18))
                context.stroke(path, with: .color(.white.opacity(0.7)), lineWidth: 2)
            }
        }
        .padding()
    }

    private var completion: Double {
        guard let first = lines.first?.startMs, let last = lines.last?.endMs, last > first else { return 0 }
        return min(1, max(0, Double(positionMs - first) / Double(last - first)))
    }
}

private enum Romaniser {
    static func romanise(_ text: String) -> String {
        // Keep Latin text unchanged; this preserves provider text until a full script-aware
        // romanisation service is connected on iOS.
        text
    }
}
