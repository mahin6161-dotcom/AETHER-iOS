import AVFoundation
import Combine
import Foundation

public struct AetherTrack: Identifiable, Equatable {
    public let id = UUID()
    public let title: String
    public let artist: String
    public let url: URL

    public init(title: String, artist: String = "Unknown Artist", url: URL) {
        self.title = title
        self.artist = artist
        self.url = url
    }
}

public enum AetherRepeatMode: String, CaseIterable {
    case off
    case all
    case one
}

/// AVPlayer-backed local and HTTP(S) audio playback.
/// The source may be an MP3 file URL or a progressive/HLS stream URL supplied by a music service.
@MainActor
public final class MusicPlayer: ObservableObject {
    public static let shared = MusicPlayer()

    @Published public private(set) var track: AetherTrack?
    @Published public private(set) var isPlaying = false
    @Published public private(set) var duration: Double = 0
    @Published public private(set) var position: Double = 0
    @Published public private(set) var errorMessage: String?
    @Published public private(set) var queue: [AetherTrack] = []
    @Published public private(set) var queueIndex: Int = 0
    @Published public var repeatMode: AetherRepeatMode = .off
    @Published public var shuffleEnabled = false

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?

    private init() {
        configureAudioSession()
    }

    public func play(_ track: AetherTrack) {
        errorMessage = nil
        if self.track?.url != track.url {
            removeObservers()
            self.track = track
            let item = AVPlayerItem(url: track.url)
            player = AVPlayer(playerItem: item)
            observe(item: item)
        }
        player?.play()
        isPlaying = true
    }

    public func play(_ track: AetherTrack, queue: [AetherTrack]) {
        self.queue = queue.isEmpty ? [track] : queue
        queueIndex = self.queue.firstIndex(of: track) ?? 0
        play(track)
    }

    public func next() {
        guard !queue.isEmpty else { return }
        if repeatMode == .one { seek(to: 0); player?.play(); isPlaying = true; return }
        let nextIndex: Int
        if shuffleEnabled, queue.count > 1 {
            var candidate = queueIndex
            while candidate == queueIndex { candidate = Int.random(in: 0..<queue.count) }
            nextIndex = candidate
        } else if queueIndex + 1 < queue.count {
            nextIndex = queueIndex + 1
        } else if repeatMode == .all {
            nextIndex = 0
        } else {
            pause()
            return
        }
        queueIndex = nextIndex
        play(queue[nextIndex])
    }

    public func previous() {
        if position > 3 { seek(to: 0); return }
        guard !queue.isEmpty else { seek(to: 0); return }
        queueIndex = queueIndex > 0 ? queueIndex - 1 : (repeatMode == .all ? queue.count - 1 : 0)
        play(queue[queueIndex])
    }

    public func togglePlayback() {
        guard player != nil else { return }
        if isPlaying { pause() } else { player?.play(); isPlaying = true }
    }

    public func pause() {
        player?.pause()
        isPlaying = false
    }

    public func seek(to seconds: Double) {
        let target = max(0, min(seconds, duration > 0 ? duration : seconds))
        player?.seek(to: CMTime(seconds: target, preferredTimescale: 600))
        position = target
    }

    public func stop() {
        player?.pause()
        player = nil
        track = nil
        isPlaying = false
        position = 0
        duration = 0
        removeObservers()
    }

    private func observe(item: AVPlayerItem) {
        timeObserver = player?.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.25, preferredTimescale: 600), queue: .main) { [weak self] time in
            guard let self else { return }
            self.position = max(0, time.seconds.isFinite ? time.seconds : 0)
            let itemDuration = item.duration.seconds
            if itemDuration.isFinite && itemDuration > 0 { self.duration = itemDuration }
        }
        endObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak self] _ in
            self?.next()
        }
        let initialDuration = item.asset.duration.seconds
        if initialDuration.isFinite && initialDuration > 0 { duration = initialDuration }
    }

    private func removeObservers() {
        if let timeObserver, let player { player.removeTimeObserver(timeObserver) }
        timeObserver = nil
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = nil
    }

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.allowAirPlay])
            try session.setActive(true)
        } catch {
            errorMessage = "Audio output could not be configured."
        }
    }
}
