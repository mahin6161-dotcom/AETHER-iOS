// AETHER Glass System
// Liquid glass aesthetic from AETHER Android
// Single glass material: tab bar's glass never changed
// Everything else drawn from it: pills, keys, sheets

import SwiftUI

// MARK: - GlassWeight (port from Android GlassWeight)
// Design dictate: never change the tab bar's own glass
// Everything else is made from it

public enum GlassWeight {
    // Tab bar's own glass — never modify
    case control

    // Dragged selector's clear lens
    case key

    // Sheet the same glass with a deeper frost
    case pane

    // Regular glass surface frost level (8dp per Android)
    case standard // frost: 8dp

    // Deeper frost for panes
    case deep // frost > 8dp
}

// MARK: - LiquidGlass (port from Android LiquidGlass)
// Values: frost 8dp, lens 24 by 24 with colour fringing
// Stretch never carries an edge more than 6dp past where it rests

public struct LiquidGlass {
    // Frost level in dp (design points)
    public static let frost: CGFloat = 8.0

    // Lens size: 24x24 dp with colour fringing
    public static let lensSize: CGSize = CGSize(width: 24, height: 24)

    // Colour fringing around the lens
    public static let lensFringing: Color = Color.aetherSilver.opacity(0.3)

    // Stretch rule: never carry edge more than 6dp past where it rests
    public static func clampStretch(_ distance: CGFloat) -> CGFloat {
        min(distance, 6.0)
    }
}

// MARK: - Glass Surfaces

// Base glass view with liquid glass aesthetic
// Samples the page by reference (drawn every frame)
public struct GlassView<Content: View>: View {
    let sampledContent: () -> Content  // Content that glass sits on top of
    let frost: CGFloat              // Frost level in dp (default: 8)

    public init(frost: CGFloat = LiquidGlass.frost, @ViewBuilder content: @escaping () -> Content) {
        self.frost = frost
        self.sampledContent = content
    }

    public var body: some View {
        // Sample the underlying content (visually "reference" sampling)
        // In a full implementation, this would use a texture or offscreen rendering
        // for each frame, following Android's "glass samples the page by reference" approach
        sampledContent()
            .modifier(GlassFrostModifier(frost: frost))
    }
}

// MARK: - Glass Frost Modifier

// Applies the liquid glass frost effect
// Android: `Modifier.liquidGlass` with `GlassWeight` values
private struct GlassFrostModifier: ViewModifier {
    let frost: CGFloat

    func body(content: Content) -> some View {
        content
            .background(
                // Frosted glass effect
                Rectangle()
                    .fill(.ultraThinMaterial)  // Base iOS material
                    .opacity(0.3)              // Subtle frost
            )
            // In full implementation, this would use a custom shader or
            // Metal-based liquid glass rendering matching Android's values
    }
}

// MARK: - Key (port from Android GlassWeight.Key)
// Dragged selector's clear lens

public struct GlassKey: View {
    let image: Image?       // Icon/image inside the key (play/pause, etc.)
    let action: () -> Void  // Action when tapped

    public init(image: Image? = nil, action: @escaping () -> Void) {
        self.image = image
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ZStack {
                // Clear lens background
                Circle()
                    .fill(Color.clear)  // Truly clear, shows underlying glass

                // Icon/image if provided
                if let image = image {
                    image
                        .renderingMode(.template)
                        .foregroundColor(.aetherWhite)
                }
            }
            .frame(width: 44, height: 44)  // Touch target size
        }
    }
}

// MARK: - Pane (port from Android Pane)
// Same glass with a deeper frost

public struct GlassPane<Content: View>: View {
    let content: () -> Content

    public init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    public var body: some View {
        GlassView(frost: 16) {  // Deeper frost than standard 8dp
            content()
        }
    }
}

// MARK: - Control (port from Android GlassWeight.Control tab bar control)
// Used for tab bar items, selectors, etc.

public struct GlassControl: View {
    let label: String   // Label text (plain spaced capitals, never capsule)
    let action: () -> Void

    public init(label: String, action: @escaping () -> Void) {
        self.label = label
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(label)
                .font(Montserrat.bold)  // Montserrat bold for capitals
                .foregroundColor(.aetherWhite)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial)  // Glass background
                .clipShape(Capsule())
                .overlay(
                    // Lens rim draw: subtle rim when selected
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(.white, lineWidth: 1)
                        .opacity(0.3)
                )
        }
    }
}

// MARK: - Tab Bar (single glass, never changed)

// AETHER design dictate: One glass: the tab bar's. Never change the tab bar's own glass.
// Everything else is made from it: pills and keys are its dragged selector's clear lens
// Sheets the same glass with a deeper frost (Pane).

// Custom tab bar following AETHER design
public struct AetherTabBar: View {
    @Binding var selection: Int
    let tabs: [TabItem]

    public init(selection: Binding<Int>, tabs: [TabItem]) {
        self._selection = selection
        self.tabs = tabs
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs) { tab in
                GlassControl(
                    label: tab.label,
                    action: { withAnimation { selection = tab.tag } }
                )
                .frame(maxWidth: .infinity)
                .background(
                    // Glass selection pill: when held, becomes a lens over its own glass
                    // When not held, just standard glass
                    RoundedRectangle(cornerRadius: 32)
                        .fill(.ultraThinMaterial)
                        .opacity(selection == tab.tag ? 0.5 : 0.2)
                )
            }
        }
        .glassWeight(.control)  // Design dictate: tab bar's own glass never changed
    }
}

// Extension to apply glassWeight (custom environment value)
private struct GlassWeightEnvironmentKey: EnvironmentKey {
    static let defaultValue: GlassWeight = .control
}

extension EnvironmentValues {
    var glassWeight: GlassWeight {
        get { self[GlassWeightEnvironmentKey.self] }
        set { self[GlassWeightEnvironmentKey.self] = newValue }
    }
}

extension View {
    func glassWeight(_ weight: GlassWeight) -> some View {
        environment(\.glassWeight, weight)
    }
}

// MARK: - TabItem

public struct TabItem: Identifiable {
    let label: String
    let systemImage: String?
    let tag: Int

    public var id: Int { tag }

    public init(label: String, systemImage: String? = nil, tag: Int) {
        self.label = label
        self.systemImage = systemImage
        self.tag = tag
    }
}

// Default AETHER tab items
extension AetherTabBar {
    static let `default`: [TabItem] = [
        TabItem(label: "Home", systemImage: "music.note", tag: 0),
        TabItem(label: "Library", systemImage: "square.grid.2x2", tag: 1),
        TabItem(label: "Now Playing", systemImage: "play.fill", tag: 2),
        TabItem(label: "Equalizer", systemImage: "waveform", tag: 3),
        TabItem(label: "Settings", systemImage: "gear", tag: 4)
    ]
}

// MARK: - Halftone Statue (port from Android DotMorph)
// 12 antique figures, dot mesh, Hilbert curve pairing

// Halftone lattice and tone structure
public struct HalftoneLattice {
    // Dot rank by brightness: 24 equal shares
    // Within each share: paired by rank between two prints
    // Hilbert curve for dot positioning

    // Android: 372 MB GPU limit on A059; iOS: reduced vertex count
    // This struct defines the halftone mesh data

    // Dot positions (indices into the 12-print mesh)
    let dotPositions: [CGPoint]

    // Pairing: which two dots hand over at each change
    let pairings: [(Int, Int)]

    // Print order: which print is active at any time
    var printOrder: [Int]

    // Constructor for 12-print halftone statue
    public init(size: CGSize) {
        // Generate 12 dots (one per print/statue figure)
        // In full implementation, these would be placed according to
        // the halftone lattice and Hilbert curve pairing

        // Placeholder: 12 evenly spaced positions around a circle
        let dotCount = 12
        dotPositions = (0..<dotCount).map { i in
            let angle = 2 * .pi * CGFloat(i) / CGFloat(dotCount) - .pi / 2
            return CGPoint(
                x: size.width / 2 + size.width / 3 * cos(angle),
                y: size.height / 2 + size.height / 3 * sin(angle)
            )
        }

        // Pairings: each dot pairs with another; hand over without jump
        // Simplified pairing: dot i pairs with dot (i + 6) % 12 (opposite prints)
        pairings = (0..<dotCount).map { i in (i, (i + 6) % dotCount) }

        // Print order: which print is currently active
        // Starts at 0, cycles through 0..<11
        printOrder = (0..<dotCount).map { $0 }
    }

    // Advance to next print in cycle
    mutating func advancePrint() {
        // Cycle print order
        if !printOrder.isEmpty {
            let first = printOrder.removeFirst()
            printOrder.append(first)
        }
    }
}

// MARK: - DotMorph (port from Android core/designsystem/.../art/DotMorph.kt)
// Programmable mesh of one quad per visible dot
// Dots ranked by brightness in 24 equal shares, and within a share
// along a Hilbert curve, then paired by rank between the two prints.
// Built off the main thread before each change and dropped after;
// each frame is one uniform and one draw call.
// Dots use the halftone's lattice and tone, so the prints at either end
// hand over without a jump.

// Android: 372 MB GPU on A059; iOS: reduced vertex count
//: This would be implemented via Metal or Core Animation in iOS

// Simplified Halftone Statue view
public struct HalftoneStatue: View {
    // 12 antique figures from AETHER
    let statues: [String]

    // Timer for 9-second cycle
    @State private var cycleTimer: Timer?

    // Current print index
    @State private var currentPrintIndex = 0

    // Lattice for positioning
    @State private var lattice: HalftoneLattice?

    // Animation state
    @State private var animationProgress: CGFloat = 0

    public init() {
        // 12 antique figures from AETHER
        self.statues = [
            "Statue 1", "Statue 2", "Statue 3", "Statue 4",
            "Statue 5", "Statue 6", "Statue 7", "Statue 8",
            "Statue 9", "Statue 10", "Statue 11", "Statue 12"
        ]

        // Initialize lattice
        self.lattice = HalftoneLattice(size: CGSize(width: 200, height: 200))

        // Start timer for 9-second cycle
        startTimer()
    }

    // MARK: - Timer Management

    private func startTimer() {
        stopTimer()

        cycleTimer = Timer.scheduledTimer(withTimeInterval: 9.0, repeats: true) { _ in
            // Advance to next print configuration
            lattice?.advancePrint()
            withAnimation(.spring(response: 1.5, dampingFraction: 0.8)) {
                currentPrintIndex = (currentPrintIndex + 1) % statues.count
                animationProgress = 0
            }
        }
    }

    private func stopTimer() {
        cycleTimer?.invalidate()
        cycleTimer = nil
    }

    // MARK: - Body

    public var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Pure black background
                Color.aetherBlack

                // Dot morph mesh
                if let lattice = lattice {
                    ForEach(0..<12, id: \.self) { i in
                        Circle()
                            .fill(.white)
                            .frame(width: 8, height: 8)
                            .position(
                                x: geometry.size.width / 2 + lattice.dotPositions[i].x,
                                y: geometry.size.height / 2 + lattice.dotPositions[i].y
                            )
                    }
                }

                // Selected statue label (subtle)
                VStack {
                    Spacer()
                    Text(statues[currentPrintIndex])
                        .font(Montserrat.bold)
                        .foregroundColor(.aetherWhite.opacity(0.7))
                        .padding(8)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .onAppear {
                // Ensure timer is started on appear
                startTimer()
            }
            .onDisappear {
                // Invalidate timer on disappear
                stopTimer()
            }
        }
    }
}

// MARK: - Halftone Animator (port from Android)
// Custom spring animation helper for halftone statue

public class HalftoneAnimator {
    // Spring animation with named response and damping
    public static func spring(response: CGFloat = 1.5, damping: CGFloat = 0.8) -> Animation {
        Animation.spring(response: response, dampingFraction: damping)
    }

    // Quick spring for subtle transitions
    public static func quickSpring() -> Animation {
        Animation.spring(response: 0.8, dampingFraction: 0.9)
    }
}

// MARK: - Ambient Light (port from Android ui/player/Ambient.kt)
// BitChord's MeshGradientBackground ported with its numbers:
// Four blobs at (0.20, 0.25), (0.80, 0.20), (0.75, 0.80), (0.25, 0.75)
// Orbit speeds 1, -0.7, 0.85, -1.15; one turn of the drift every 32 s
// BitChord's paletteOf (AmbientColors): swatches by population
// Colours cross over on a spring (response 1.4 s)

// Four blob ambient light for Now Playing
public struct AmbientLight: View {
    // Current song's dominant colour from artwork
    let dominantColor: Color

    // Animation state - use array for blob phases
    @State private var blobPhases: [Double] = [0, 0, 0, 0]

    // Orbit speeds (per Android: 1, -0.7, 0.85, -1.15)
    // One turn of drift every 32 s
    let orbitSpeeds = [1.0, -0.7, 0.85, -1.15]

    // Drift period: 32 seconds per full turn
    let driftPeriod: Double = 32.0

    // Blob positions from Android
    let blobPositions = [
        CGPoint(x: 0.20, y: 0.25),
        CGPoint(x: 0.80, y: 0.20),
        CGPoint(x: 0.75, y: 0.80),
        CGPoint(x: 0.25, y: 0.75)
    ]

    public init(dominantColor: Color) {
        self.dominantColor = dominantColor
    }

    public var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Four moving blobs
                ForEach(0..<4, id: \.self) { i in
                    Circle()
                        .fill(dominantColor)
                        .frame(width: 100, height: 100)
                        .position(
                            x: geometry.size.width * blobPositions[i].x + 200 * cos(blobPhases[i]),
                            y: geometry.size.height * blobPositions[i].y + 200 * sin(blobPhases[i])
                        )
                }

                // Scrim: 10% black at top to 38% at foot
                VStack {
                    Color.black.opacity(0.1)
                    Spacer()
                    Color.black.opacity(0.38)
                }
            }
            .background(Color.aetherBlack)
            .onAppear {
                // Start animation: phases advance based on driftPeriod
                let stepsPerSecond = 30.0  // ~30 fps animation
                Timer.scheduledTimer(withTimeInterval: 1.0 / stepsPerSecond, repeats: true) { _ in
                    // Advance each blob's phase based on its speed
                    for i in 0..<4 {
                        let speed = orbitSpeeds[i]
                        let phaseChange = speed / stepsPerSecond
                        blobPhases[i] += phaseChange
                    }
                }
            }
        }
    }
}
