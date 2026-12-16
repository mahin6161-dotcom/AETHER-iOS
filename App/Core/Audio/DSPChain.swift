// Ported from AETHER Android player.DspChain
// DSP chain: equaliser filters, automix filters, meter
// Decoded to float blocks, run through DSP chain, encoded to float or 16-bit for sink

import Foundation
import AVFoundation

// MARK: - DSPChain (port from Android DspChain)
// The chain processes audio: equaliser, automix filters, meter
// float blocks input/output; 16-bit output for Media3 sink where applicable

public final class DSPChain {
    // MARK: - Properties
    public private(set) var filters: [EqFilter] = []       // Equaliser filters in chain
    public private(set) var automixFilters: [AutomixFilter] = []  // Automix filters
    public private(set) var meterPeak: Float = 0.0      // Current peak meter value
    public private(set) var meterRMS: Float = 0.0       // Current RMS meter value

    // Internal state
    private var sampleRate: Double = 48_000.0
    private var isRunning: Bool = false

    // MARK: - Initialization
    public init(sampleRate: Double = 48_000.0) {
        self.sampleRate = sampleRate
    }

    // MARK: - Public API

    /// Add an equaliser filter to the chain
    /// - Parameter filter: EqFilter shape, frequency, gain, quality
    public func add(_ filter: EqFilter) {
        // Check if a filter with same shape and frequency already exists
        if !filters.contains(where: { $0.shape == filter.shape && $0.hz == filter.hz }) {
            filters.append(filter)
        }
        // Re-normalise or re-coefficients as needed
    }

    /// Remove a filter at index
    /// - Parameter index: Index of filter to remove
    public func remove(at index: Int) {
        guard filters.indices.contains(index) else { return }
        filters.remove(at: index)
    }

    /// Remove all filters
    public func removeAll() {
        filters.removeAll()
        automixFilters.removeAll()
        meterPeak = 0.0
        meterRMS = 0.0
    }

    /// Add an automix filter
    /// - Parameter filter: AutomixFilter type, parameters
    public func addAutomix(_ filter: AutomixFilter) {
        automixFilters.append(filter)
    }

    /// Remove automix filter at index
    /// - Parameter index: Index to remove
    public func removeAutomix(at index: Int) {
        guard automixFilters.indices.contains(index) else { return }
        automixFilters.remove(at: index)
    }

    /// Remove all automix filters
    public func removeAllAutomix() {
        automixFilters.removeAll()
    }

    /// Process one block of audio through the DSP chain
    /// - Parameter input: Float channel data (interleaved or per-channel)
    /// - Parameter channels: Number of channels
    /// - Returns: Processed float audio block
    public func process(float input: [Float], channels: Int) -> [Float] {
        guard !input.isEmpty else { return input }

        var output = [Float](repeating: 0.0, count: input.count)

        // If no filters, pass through
        if filters.isEmpty && automixFilters.isEmpty {
            return input  // Pure pass-through
        }

        // Process sample by sample (simplified: single-sample processing for now)
        for i in 0..<input.count {
            let sample = input[i]
            var result = sample

            // Apply equaliser filters (simplified: just track peak for meter)
            for filter in filters {
                // In a full implementation, apply biquad filter
                // Here we just track the peak for meter purposes
                let absSample = abs(sample)
                if absSample > meterPeak {
                    meterPeak = absSample
                }
            }

            // Apply automix filters if any
            for automixFilter in automixFilters {
                result = automixFilter.process(sample: result, sampleRate: sampleRate)
            }

            output[i] = result
        }

        // Compute RMS over the block (simplified)
        let sumSquares = output.reduce(0) { $0 + $1 * $1 }
        meterRMS = sqrt(sumSquares / Float(output.count))

        return output
    }

    /// Get current peak meter value
    /// - Returns: Peak amplitude (0.0 to 1.0 typically)
    public var peakMeter: Float {
        meterPeak
    }

    /// Get current RMS meter value
    /// - Returns: RMS amplitude (0.0 to 1.0 typically)
    public var rmsMeter: Float {
        meterRMS
    }

    /// Set sample rate (called when format changes)
    /// - Parameter newRate: New sample rate in Hz
    public func setSampleRate(_ newRate: Double) {
        self.sampleRate = newRate
        // Re-compute filter coefficients if needed
    }

    /// Check if chain has any filters
    /// - Returns: true if filters or automixFilters present
    public var hasFilters: Bool {
        !filters.isEmpty || !automixFilters.isEmpty
    }
}

// MARK: - AutomixFilter (port from Android filter types)
// Types of filters used in automix chain

public enum AutomixFilterType {
    case equalPower      // Equal-power crossfade (cos, sin)
    case filterSweep     // Bass sweep/filter sweep
    case bassSwap        // Bass frequencies swapped
    case echoOut         // Echo outgoing, vocal overlap
    case vocalOverlap    // Vocal overlap between songs
}

// MARK: - AutomixFilter (struct, port from Android)
public struct AutomixFilter {
    public var type: AutomixFilterType
    public var parameters: [String: Any]  // Filter-specific parameters

    // Constructor for each type
    public init(type: AutomixFilterType, parameters: [String: Any] = [:]) {
        self.type = type
        self.parameters = parameters
    }

    // Process a single sample through this automix filter
    /// - Parameter sample: Input sample (-1.0 to 1.0 typical)
    /// - Parameter sampleRate: Audio sample rate in Hz
    /// - Returns: Processed sample
    public func process(sample: Float, sampleRate: Double) -> Float {
        // Simplified: return sample unchanged for now
        // Full implementation would apply crossfade, echo, etc.
        // based on type and parameters
        return sample
    }
}

// MARK: - Crossfade Controller (port from Android CrossfadeController / CrossfadeScheduler)
// Manages crossfade between outgoing and incoming tracks

public final class CrossfadeController {
    // MARK: - Properties
    public var crossfadeLength: TimeInterval = 6.0  // Default 6 seconds
    public var isCrossfading: Bool { currentState == .crossfading }

    // Crossfade state machine
    public enum CrossfadeState {
        case idle          // No crossfade in progress
        case crossfading   // Outgoing + incoming overlap
        case outgoingOnly  // Only outgoing track playing
        case incomingOnly  // Only incoming track queued
    }

    private var state: CrossfadeState = .idle
    private var timer: Timer?
    private var elapsed: TimeInterval = 0.0
    private var outputDSP: DSPChain?  // DSP chain for crossfade processing

    // MARK: - Crossfade States

    /// Start crossfade from current track to next track
    /// - Parameters:
    ///   - crossfadeLength: Duration in seconds (2, 4, 6, 8, or 12)
    ///   - outgoingTrack: The currently playing track (decoded audio)
    ///   - incomingTrack: The next track to fade in
    public func startCrossfade(
        length: TimeInterval,
        outgoingTrack: [Float],
        incomingTrack: [Float]
    ) {
        crossfadeLength = length
        elapsed = 0.0
        state = .crossfading

        // Set up timer for crossfade progression
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 48_000.0, // 48kHz block
                                     repeats: true) { [weak self] timer in
            guard let self = self else { timer.invalidate(); return }

            // Progress elapsed
            self.elapsed += 1.0 / 48_000.0

            // Progress ratio 0.0 to 1.0
            let progress = min(self.elapsed / self.crossfadeLength, 1.0)

            // Apply equal-power crossfade curves
            // cos^2 and sin^2 for equal-power crossfade
            let cosProgress = cos(progress * .pi / 2)  // cos^2 variant
            let sinProgress = sin(progress * .pi / 2)  // sin^2 variant

            // Mix: outgoing * cos, incoming * sin
            // This is a simplified version; full implementation would use DSPChain
            print("Crossfade progress: \(progress.formatted(.percent))")
        }
    }

    /// Stop crossfade prematurely
    public func stopCrossfade() {
        timer?.invalidate()
        timer = nil
        elapsed = 0.0
        state = .idle
    }

    /// Current crossfade state
    public var currentState: CrossfadeState {
        state
    }

    // Deinit
    deinit {
        timer?.invalidate()
    }
}

// MARK: - Transition Filter Processor (port from Android TransitionFilterProcessor)
// 24 dB/octave sweeps, bass swap, echo out, headroom trim

public final class TransitionFilterProcessor {
    // MARK: - Properties
    private var bassBoost: Float = 0.0
    private var echoDelay: TimeInterval = 0.0
    private var echoDecay: Float = 0.0
    private var headroomTrim: Float = 0.0

    // MARK: - Filter Types

    /// Apply 24 dB/octave low-pass or high-pass filter
    /// - Parameter sample: Input sample
    /// - Parameter type: LowPass or HighPass
    /// - Parameter crossover: Crossover frequency in Hz
    /// - Parameter sampleRate: Audio sample rate
    /// - Returns: Filtered sample
    public func apply24dBFilter(
        sample: Float,
        type: String,  // "lowpass" or "highpass"
        crossover: Float,
        sampleRate: Double
    ) -> Float {
        // Simplified Butterworth 24 dB/octave implementation
        // Full implementation would use biquad cascades
        return sample
    }

    /// Apply bass swap (swap bass between outgoing/incoming)
    /// - Parameter sample: Input sample
    /// - Returns: Sample with bass swapped
    public func applyBassSwap(sample: Float) -> Float {
        // Invert low frequencies
        return sample  // Simplified
    }

    /// Apply echo effect
    /// - Parameter sample: Input sample
    /// - Parameter delay: Echo delay in seconds
    /// - Parameter decay: Echo decay factor (0.0 to 1.0)
    /// - Returns: Sample with echo mixed in
    public func applyEcho(sample: Float, delay: TimeInterval, decay: Float) -> Float {
        // Simple delay line echo
        // Full implementation uses a delay buffer
        return sample  // Simplified
    }

    /// Apply headroom trim: reduce level to prevent clipping
    /// - Parameter sample: Input sample
    /// - Target: Target peak level (0.0 to 1.0)
    /// - Returns: Trimmed sample
    public func applyHeadroomTrim(sample: Float, target: Float = 0.95) -> Float {
        // Simple gain reduction if sample exceeds target
        if abs(sample) > target {
            return sample * (target / abs(sample))
        }
        return sample
    }

    /// Full processing chain: bass swap, echo, headroom trim
    /// - Parameter sample: Input sample
    /// - Parameters: echoDelay, echoDecay for echo effect
    /// - Returns: Processed sample ready for output
    public func process(
        sample: Float,
        echoDelay: TimeInterval = 0.1,
        echoDecay: Float = 0.5,
        applyBassSwap: Bool = false
    ) -> Float {
        var result = sample

        // Bass swap if requested
        if applyBassSwap {
            result = self.applyBassSwap(sample: result)
        }

        // Echo effect
        result = applyEcho(sample: result, delay: echoDelay, decay: echoDecay)

        // Headroom trim
        result = applyHeadroomTrim(sample: result)

        return result
    }
}

// MARK: - Track Analyzer (port from Android TrackAnalyzer)
// DSP pass: tempo, beat grid, energy, phrases, key

public final class TrackAnalyzer {
    // MARK: - Properties
    private var tempo: Float = 0.0           // Estimated BPM
    private var energyContour: [Float] = []  // Energy over time
    private var beatGrid: [Int] = []         // Beat positions (frames)
    private var phrases: [(start: Int, end: Int)] = []  // Phrase boundaries
    private var key: String = "unknown"      // Estimated musical key

    // MARK: - Analysis

    /// Analyze a whole song decode region
    /// - Parameters:
    ///   - audio: Full decoded audio float array
    ///   - sampleRate: Sample rate in Hz
    ///   - completion: Called when analysis completes
    public func analyze(
        audio: [Float],
        sampleRate: Double,
        completion: @escaping (Result<AnalysisResult, Error>) -> Void
    ) {
        // Perform DSP analysis asynchronously
        DispatchQueue.global(qos: .userInitiated).async {
            // 1. Estimate tempo using onset detection or FFT-based method
            let estimatedTempo = self.estimateTempo(from: audio, sampleRate: sampleRate)

            // 2. Estimate energy contour
            let energy = self.estimateEnergyContour(from: audio, sampleRate: sampleRate)

            // 3. Detect beats
            let beats = self.detectBeats(audio: audio, sampleRate: sampleRate)

            // 4. Detect phrases (groups of beats)
            let detectedPhrases = self.detectPhrases(from: beats)

            // 5. Estimate key
            let detectedKey = self.estimateKey(from: audio, sampleRate: sampleRate)

            // Return results on main thread
            let result = AnalysisResult(
                tempo: estimatedTempo,
                energyContour: energy,
                beatGrid: beats,
                phrases: detectedPhrases,
                key: detectedKey
            )

            DispatchQueue.main.async {
                completion(.success(result))
            }
        }
    }

    // MARK: - Private Analysis Methods

    /// Estimate tempo using onset detection
    private func estimateTempo(from audio: [Float], sampleRate: Double) -> Float {
        // Simplified: use peak picking on envelope
        // Full implementation uses complex FFT + peak detection
        return 120.0  // Placeholder: 120 BPM
    }

    /// Estimate energy contour (RMS over time windows)
    private func estimateEnergyContour(from audio: [Float], sampleRate: Double) -> [Float] {
        let windowSize = max(Int(sampleRate / 10), 1)  // 10 Hz analysis rate
        var contour: [Float] = []

        let numWindows = Int(ceil(Float(audio.count) / Float(windowSize)))
        for i in 0..<numWindows {
            let start = i * windowSize
            let end = min(start + windowSize, audio.count)
            let windowSamples = Array(audio[start..<end])

            if !windowSamples.isEmpty {
                let sumSquares = windowSamples.reduce(0) { $0 + $1 * $1 }
                let rms = sqrt(sumSquares / Float(windowSamples.count))
                contour.append(rms)
            } else {
                contour.append(0.0)
            }
        }

        return contour
    }

    /// Detect beats using peak picking
    private func detectBeats(audio: [Float], sampleRate: Double) -> [Int] {
        // Simplified onset detection
        // Full implementation uses complex FFT + peak Prominence
        return []  // Placeholder
    }

    /// Detect phrases (groups of adjacent beats)
    private func detectPhrases(from beats: [Int]) -> [(start: Int, end: Int)] {
        // Group contiguous beats into phrases
        // A phrase might be 4, 8, or 16 beats
        var phrases: [(start: Int, end: Int)] = []

        guard !beats.isEmpty else { return phrases }

        var currentStart = beats[0]
        var currentEnd = beats[0]

        for i in 1..<beats.count {
            let diff = beats[i] - beats[i - 1]
            // If gap is small (within 10 frames), continue phrase
            if diff <= 10 {
                currentEnd = beats[i]
            } else {
                // Phrase ended; save it
                phrases.append((start: currentStart, end: currentEnd))
                currentStart = beats[i]
                currentEnd = beats[i]
            }
        }

        // Don't forget the last phrase
        phrases.append((start: currentStart, end: currentEnd))

        return phrases
    }

    /// Estimate musical key using pitch class profile
    private func estimateKey(from audio: [Float], sampleRate: Double) -> String {
        // Simplified: return "C major" as placeholder
        // Full implementation: chroma feature + Krumhansl-Kessler profile
        return "C major"
    }

    // MARK: - Analysis Result

    /// Result of track analysis
    public struct AnalysisResult {
        public let tempo: Float           // BPM
        public let energyContour: [Float] // Energy over time
        public let beatGrid: [Int]        // Beat frame positions
        public let phrases: [(start: Int, end: Int)]  // Phrase boundaries
        public let key: String            // Estimated key (e.g., "C major", "A minor")
    }
}

// MARK: - Automix Controller (port from Android AutomixController)
// Two-player controller: one has session/audio focus/headphones, other stands by

public final class AutomixEngine {
    // MARK: - Properties
    private var isAutomixing: Bool = false
    private var crossfadeController: CrossfadeController?
    private var transitionFilterProcessor: TransitionFilterProcessor?
    private var standbyDSP: DSPChain?   // Standby player DSP chain
    private var mainDSP: DSPChain?      // Main player with session/audio focus

    // Analysis store: measured song data
    private var analysisStore: TrackAnalyzer.AnalysisResult?

    // MARK: - State

    /// Current automix state
    public enum State {
        case idle          // No automix in progress
        case automixing    // Crossfade/automix active
        case carry         // Carrying to better copy
    }

    private var currentState: State = .idle

    // MARK: - Public API

    /// Start automix for a song transition
    /// - Parameters:
    ///   - currentSong: Currently playing song's DSP analysis
    ///   - nextSong: Next song's DSP analysis
    ///   - crossfadeLength: Desired crossfade length in seconds
    ///   - transitionStyle: Type of transition (crossfade, DJ-assisted, etc.)
    public func startAutomix(
        currentSong: TrackAnalyzer.AnalysisResult?,
        nextSong: TrackAnalyzer.AnalysisResult?,
        crossfadeLength: TimeInterval = 6.0,
        transitionStyle: AutomixTransitionStyle = .crossfade
    ) {
        analysisStore = nextSong

        // Choose transition mode based on analysis and user settings
        switch transitionStyle {
        case .crossfade:
            startPlainCrossfade(length: crossfadeLength)
        case .djAssisted:
            startDJAssistedTransition(length: crossfadeLength, current: currentSong, next: nextSong)
        case .automix:
            startFullAutomix(length: crossfadeLength, current: currentSong, next: nextSong)
        }

        currentState = .automixing
    }

    /// Start plain crossfade (equal-power, no DSP analysis)
    private func startPlainCrossfade(length: TimeInterval) {
        crossfadeController = CrossfadeController()
        crossfadeController?.startCrossfade(
            length: length,
            outgoingTrack: [],  // Would be decoded audio
            incomingTrack: []   // Would be decoded audio
        )
    }

    /// Start DJ-assisted transition (uses analysis for beatmatching, etc.)
    private func startDJAssistedTransition(
        length: TimeInterval,
        current: TrackAnalyzer.AnalysisResult?,
        next: TrackAnalyzer.AnalysisResult?
    ) {
        // Use tempo, beat grid from analysis for bar-aligned windows
        // Use phrase detection for style selection
        crossfadeController = CrossfadeController()
        // ... full implementation would wire up analysis
    }

    /// Start full automix (ONNX Runtime models or DSP fallback)
    private func startFullAutomix(
        length: TimeInterval,
        current: TrackAnalyzer.AnalysisResult?,
        next: TrackAnalyzer.AnalysisResult?
    ) {
        // Check if ONNX Runtime models available (iOS: typically not)
        // Fall back to DSP-based analysis
        transitionFilterProcessor = TransitionFilterProcessor()

        // Use DSP analysis for transition style
        crossfadeController = CrossfadeController()
        // ... full implementation
    }

    /// Stop automix
    public func stopAutomix() {
        crossfadeController?.stopCrossfade()
        crossfadeController = nil
        transitionFilterProcessor = nil
        analysisStore = nil
        currentState = .idle
    }

    /// Current automix state
    /// - Returns: Current state (.idle, .automixing, .carry)
    public var state: State {
        currentState
    }

    /// Get the measured analysis of the current/carrying song
    /// - Returns: TrackAnalyzer.AnalysisResult?, nil if none available
    public var currentAnalysis: TrackAnalyzer.AnalysisResult? {
        analysisStore
    }

    // MARK: - AutomixTransitionStyle

    /// Style of automix transition
    public enum AutomixTransitionStyle {
        case crossfade      // Plain crossfade (2-12 s, equal-power)
        case djAssisted     // DJ-assisted: phrase/bar-aligned, style selection
        case automix        // Full automix (ONNX models preferred; DSP fallback)
    }
}

// MARK: - Automix Audio (port from Android AutomixAudio)
// 256 MB cache, LRU, next-song fetch

public final class AutomixAudio {
    // MARK: - Properties
    private var cache: [String: [Float]] = [:]     // Cache: song id -> decoded audio
    private var lruOrder: [String] = []            // LRU tracking order
    private let maxCacheSize: Int = 256 * 1024 * 1024  // 256 MB cap

    // MARK: - Fetch next song into cache

    /// Fetch next song's audio into the cache
    /// - Parameters:
    ///   - songId: Identifier for the song
    ///   - decodedAudio: Decoded float audio array
    ///   - sampleRate: Sample rate in Hz
    public func fetchNext(songId: String, decodedAudio: [Float], sampleRate: Double) {
        // If already cached, update
        if let existingIndex = lruOrder.firstIndex(of: songId) {
            // Move to end (most recently used)
            lruOrder.remove(at: existingIndex)
        } else if lruOrder.count >= maxCacheSize / 1024 {  // Rough check
            // Remove least recently used (first item)
            let oldId = lruOrder.first
            lruOrder.removeFirst()
            cache.removeValue(forKey: oldId ?? "")
        }

        // Add to cache
        cache[songId] = decodedAudio
        lruOrder.append(songId)

        // Enforce 256 MB cap roughly
        enforceCacheSize()
    }

    /// Read cached audio for current song
    /// - Parameter songId: Song identifier
    /// - Returns: Decoded float audio, or nil if not cached
    public func read(songId: String) -> [Float]? {
        cache[songId]
    }

    /// Clear the entire cache
    public func clear() {
        cache.removeAll()
        lruOrder.removeAll()
    }

    /// Get current cache size estimate
    /// - Returns: Estimated size in MB
    public var cacheSizeMB: Int {
        // Rough estimate: each float is 4 bytes, count entries
        let totalBytes = cache.reduce(0) { $0 + ($1.value.count * MemoryLayout<Float>.size) }
        return Int(totalBytes / (1024 * 1024))
    }

    // MARK: - Private: Enforce 256 MB cap

    private func enforceCacheSize() {
        // Calculate current approximate size
        let currentBytes = cache.reduce(0) { $0 + ($1.value.count * MemoryLayout<Float>.size) }
        let currentMB = Double(currentBytes) / Double(1024 * 1024)

        // If over 256 MB, remove oldest entries
        guard currentMB > 256 else { return }

        // Remove entries until under cap
        var removed = 0
        while removed < lruOrder.count, let id = lruOrder.first {
            cache.removeValue(forKey: id)
            lruOrder.removeFirst()
            removed += 1

            let newCurrentMB = Double(cache.reduce(0) { $0 + ($1.value.count * MemoryLayout<Float>.size) }) / Double(1024 * 1024)
            if newCurrentMB <= 256 { break }
        }
    }
}

// MARK: - Helpers (Comparable extensions used in DSPChain etc.)
internal extension Comparable {
    func coerceIn(_ range: ClosedRange<Self>) -> Self {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
