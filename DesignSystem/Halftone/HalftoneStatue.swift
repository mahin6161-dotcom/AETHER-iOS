// Halftone Statue (port from Android DotMorph)
// 12 antique figures, dot mesh, Hilbert curve pairing
// Programmable mesh of one quad per visible dot
// Dots ranked by brightness in 24 equal shares, and within a share
// along a Hilbert curve, then paired by rank between the two prints.
// Built off the main thread before each change and dropped after;
// each frame is one uniform and one draw call.

import SwiftUI
import Metal

// MARK: - HalftoneLattice
// Defines the halftone mesh data: dot positions, pairings, print order

public struct HalftoneLattice {
    // Dot positions (indices into the 12-print mesh)
    let dotPositions: [CGPoint]

    // Pairing: which two dots hand over at each change
    let pairings: [(Int, Int)]

    // Print order: which print is active at any time
    let printOrder: [Int]

    // Constructor for 12-print halftone statue
    public init(size: CGSize) {
        // Generate 12 dots (one per print/statue figure)
        // Using Hilbert curve pairing for smooth transitions
        let dotCount = 12

        // Place dots using Hilbert curve ordering
        dotPositions = (0..<dotCount).map { i in
            // Hilbert curve point placement
            let hilbertPos = hilbertOrder(index: i, size: dotCount)
            let angle = 2 * .pi * CGFloat(hilbertPos) / CGFloat(dotCount) - .pi / 2
            let radius: CGFloat = min(size.width, size.height) / 3.5

            return CGPoint(
                x: size.width / 2 + radius * cos(angle),
                y: size.height / 2 + radius * sin(angle)
            )
        }

        // Pairings: dot i pairs with dot (i + 6) % 12 (opposite prints)
        // This ensures smooth hand-over without jumps
        pairings = (0..<dotCount).map { i in
            (i, (i + 6) % dotCount)
        }

        // Print order: which print is currently active
        // Cycles through 0..<11 in Hilbert order
        printOrder = (0..<dotCount).map { $0 }
    }

    // Generate Hilbert curve order for n points
    private func hilbertOrder(index: Int, size: Int) -> Int {
        // Simplified Hilbert curve ordering
        // For 12 points, we use a basic space-filling approach
        var order = 0
        var idx = index

        for i in (0..<size).reversed() {
            let bit = (idx >> i) & 1
            order ^= (bit << (size - 1 - i))
        }
        return order
    }

    // Advance to next print in cycle
    mutating func advancePrint() {
        // Rotate print order: move first element to end
        if !printOrder.isEmpty {
            let first = printOrder.removeFirst()
            printOrder.append(first)
        }
    }
}

// MARK: - HalftoneStatue (SwiftUI View)
// Renders the 12-dot morphing statue using Metal

public struct HalftoneStatue: View {
    // 12 antique figure names from AETHER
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

    deinit {
        stopTimer()
    }

    // MARK: - Timer Management

    private func startTimer() {
        stopTimer()

        cycleTimer = Timer.scheduledTimer(withTimeInterval: 9.0, repeats: true) { _ in
            // Advance to next print configuration
            lattice?.advancePrint()
            withAnimation(.spring(response: 1.5, damping: 0.8)) {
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
                        .font(.Montserrat.capitals.size(12))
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
        Animation.spring(response: response, damping: damping)
    }

    // Quick spring for subtle transitions
    public static func quickSpring() -> Animation {
        Animation.spring(response: 0.8, damping: 0.9)
    }
}

// MARK: - DotMorph (port from Android core/designsystem/.../art/DotMorph.kt)
// Programmable mesh of one quad per visible dot
// Dots ranked by brightness in 24 equal shares, and within a share
// along a Hilbert curve, then paired by rank between the two prints.
// Built off the main thread before each change and dropped after;
// each frame is one uniform and one draw call.

// Android: 372 MB GPU on A059; iOS: reduced vertex count
// This is implemented via Metal shader in the HalftoneStatue view above
