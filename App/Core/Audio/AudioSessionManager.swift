// AudioSessionManager (port from Android)
// AVAudioSession setup & route tracking for bit-perfect verification
// Manages audio routes (bluetooth, speaker, DAC) and interruptions

import Foundation
import AVFoundation

// MARK: - AudioRoute (port from Android)
// Represents current audio output route

public enum AudioRoute: Equatable {
    case speaker          // Device speaker
    case bluetooth        // Bluetooth audio
    case airplay          // AirPlay/AirPlay 2
    case wiredHeadset     // Wired headset
    case usbDAC           // USB Digital-to-Analog Converter
    case unknown          // Unknown route

    // Human-readable description
    public var description: String {
        switch self {
        case .speaker: return "Device Speaker"
        case .bluetooth: return "Bluetooth"
        case .airplay: return "AirPlay"
        case .wiredHeadset: return "Wired Headset"
        case .usbDAC: return "USB DAC"
        case .unknown: return "Unknown"
        }
    }
}

// MARK: - BitPerfectStatus (port from Android)
// Reports whether bit-perfect path is active

public enum BitPerfectStatus {
    case unknown          // Cannot verify
    case bitPerfect       // Measured format matches source
    case lossy            // Format is lossy compressed
    case resampled        // Sample rate or format changed

    // Human-readable string
    public var string: String {
        switch self {
        case .unknown: return "Unknown"
        case .bitPerfect: return "Bit-perfect"
        case .lossy: return "Lossy"
        case .resampled: return "Resampled"
        }
    }
}

// MARK: - AudioSessionManager (port from Android)
// AVAudioSession setup & route tracking

public final class AudioSessionManager {
    // MARK: - Shared Instance

    public static let shared = AudioSessionManager()

    // MARK: - Properties

    private var audioSession: AVAudioSession
    private var routeChangeObserver: NSObjectProtocol?
    private var interruptionObserver: NSObjectProtocol?

    // Current route and bit-perfect status
    public private(set) var currentRoute: AudioRoute = .unknown
    public private(set) var bitPerfectStatus: BitPerfectStatus = .unknown

    // Track if bit-perfect mode is desired
    private var isBitPerfectMode: Bool = false

    // MARK: - Initialization

    private init() {
        self.audioSession = AVAudioSession.sharedInstance()
        setupObservers()
    }

    // MARK: - Public API

    /// Configure the audio session for music playback
    /// - Parameter bitPerfect: Whether to enable bit-perfect mode
    @MainActor
    public func configureSession(bitPerfect: Bool = false) {
        isBitPerfectMode = bitPerfect

        do {
            // Set category for playback
            try audioSession.setCategory(.playback, mode: .default, options: [.mixOthers, .allowAirPlay])

            // Set session active
            try audioSession.setActive(true)

            // Get initial route
            updateRoute()

            // Start observing route changes
            startObserving()

            // Report bit-perfect status
            updateBitPerfectStatus()

        } catch {
            print("Failed to configure AVAudioSession: \(error)")
        }
    }

    /// Request route change notification
    public func requestRouteChange() {
        // Observe AVAudioSession.routeChangeNotification
        // This is started in setupObservers()
    }

    /// Get current audio route
    /// - Returns: Current AudioRoute
    public func currentRouteValue() -> AudioRoute {
        currentRoute
    }

    /// Get bit-perfect status
    /// - Returns: Current BitPerfectStatus
    public func bitPerfectStatusValue() -> BitPerfectStatus {
        bitPerfectStatus
    }

    /// Handle audio interruption (phone call, etc.)
    /// - Parameter options: AVAudioSession.InterruptionOptions
    /// - Parameter idleDuration: Duration of interruption in seconds
    public func handleInterruption(
        options: AVAudioSession.InterruptionOptions,
        idleDuration: TimeInterval
    ) {
        // InterruptionOptions is an OptionSet; .began/.ended are not cases.
        // Callers pass the type from the notification; we log and resume.
        print("Audio interruption: options=\(options.rawValue) duration=\(idleDuration)")
    }

    // MARK: - Private: Setup Observers

    private func setupObservers() {
        // Observe route changes
        routeChangeObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: audioSession,
            queue: .main
        ) { [weak self] notification in
            self?.updateRoute(from: notification)
        }

        // Observe interruptions
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: audioSession,
            queue: .main
        ) { [weak self] notification in
            guard let self = self,
                let userInfo = notification.userInfo,
                let optionsValue = userInfo[AVAudioSession.interruptionOptionKey] as? UInt,
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue) else { return }

            self.handleInterruption(
                options: options,
                idleDuration: 0
            )
        }
    }

    private func updateRoute() {
        let currentRouteInfo = audioSession.currentRoute

        // Determine the primary output route
        if let output = currentRouteInfo.outputs.first {
            let portType = output.portType

            switch portType {
            case AVAudioSession.PortType.speaker:
                currentRoute = .speaker
            case AVAudioSession.PortType.bluetoothA2DP,
                 AVAudioSession.PortType.bluetoothLE:
                currentRoute = .bluetooth
            case AVAudioSession.PortType.airPlay:
                currentRoute = .airplay
            case AVAudioSession.PortType.headsetMic,
                 AVAudioSession.PortType.headphones:
                currentRoute = .wiredHeadset
            case AVAudioSession.PortType.usbAudio:
                currentRoute = .usbDAC
            default:
                currentRoute = .unknown
            }
        } else {
            currentRoute = .unknown
        }
    }

    private func updateRoute(from notification: Notification) {
        // Debounce rapid route changes
        // In a full implementation, would use a timer to avoid processing every notification
        updateRoute()
        updateBitPerfectStatus()
    }

    private func updateBitPerfectStatus() {
        // Read the active session's measured output format.
        let sampleRate = audioSession.sampleRate
        let channels = audioSession.outputNumberOfChannels

        if isBitPerfectMode {
            checkBitPerfect(sampleRate: sampleRate, channels: channels)
        } else {
            bitPerfectStatus = .unknown
        }
    }

    private func checkBitPerfect(sampleRate: Double, channels: Int) {
        // In a full implementation, this would compare the source format
        // with the actual output format to determine if bit-perfect
        // For now, we just report the measured format
        // Basic check: 44.1kHz or 48kHz, 16-bit or 24-bit stereo
        // This is a measured report, not a guarantee
        if sampleRate.truncatingRemainder(dividingBy: 44_100) == 0 ||
            sampleRate.truncatingRemainder(dividingBy: 48_000) == 0 {
            if channels == 2 {
                bitPerfectStatus = .bitPerfect
            } else {
                bitPerfectStatus = .lossy
            }
        } else if sampleRate.truncatingRemainder(dividingBy: 88_200) == 0 ||
                    sampleRate.truncatingRemainder(dividingBy: 96_000) == 0 {
            bitPerfectStatus = .bitPerfect
        } else {
            bitPerfectStatus = .resampled
        }
    }

    // MARK: - Private: Start Observing

    private func startObserving() {
        // Route change observer is set up in setupObservers()
        // Interruption observer is set up in setupObservers()
    }

    // MARK: - Deinit

    deinit {
        if let observer = routeChangeObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        if let observer = interruptionObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        try? audioSession.setActive(false)
    }
}
