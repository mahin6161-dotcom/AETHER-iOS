import SwiftUI
import UniformTypeIdentifiers
import Foundation

public struct PlayerView: View {
    @ObservedObject private var player: MusicPlayer
    @State private var showingImporter = false
    @State private var streamURL = ""
    @State private var streamError: String?

    public init(player: MusicPlayer = .shared) {
        self._player = ObservedObject(wrappedValue: player)
    }

    public var body: some View {
        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(player.track?.title ?? "Nothing playing")
                        .font(.headline)
                        .foregroundColor(.aetherWhite)
                    Text(player.track?.artist ?? "Choose an MP3 or paste a stream URL")
                        .font(.caption)
                        .foregroundColor(.aetherSilver)
                        .lineLimit(1)
                }
                Spacer()
                Button { showingImporter = true } label: {
                    Image(systemName: "folder.badge.plus")
                        .font(.title3)
                        .foregroundColor(.aetherWhite)
                }
                .accessibilityLabel("Choose audio file")
            }

            Slider(value: Binding(get: { player.position }, set: { player.seek(to: $0) }), in: 0...max(player.duration, 1))
                .tint(.aetherWhite)

            HStack {
                Text(format(player.position))
                Spacer()
                Button { player.previous() } label: {
                    Image(systemName: "backward.fill")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Previous track")
                Button { player.togglePlayback() } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.title2)
                        .frame(width: 48, height: 48)
                        .background(Color.aetherWhite)
                        .foregroundColor(.aetherBlack)
                        .clipShape(Circle())
                }
                .disabled(player.track == nil)
                Button { player.next() } label: {
                    Image(systemName: "forward.fill")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Next track")
                Spacer()
                Text(format(player.duration))
            }
            .font(.caption.monospacedDigit())
            .foregroundColor(.aetherSilver)

            HStack {
                TextField("https://… audio stream or HLS URL", text: $streamURL)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                Button("Stream") { startStream() }
                    .buttonStyle(.bordered)
                    .tint(.aetherWhite)
            }

            HStack {
                Toggle("Shuffle", isOn: $player.shuffleEnabled)
                Spacer()
                Menu {
                    ForEach(AetherRepeatMode.allCases, id: \.self) { mode in
                        Button(mode.rawValue.capitalized) { player.repeatMode = mode }
                    }
                } label: {
                    Label("Repeat: \(player.repeatMode.rawValue.capitalized)", systemImage: "repeat")
                        .font(.caption)
                }
            }
            .font(.caption)
            .foregroundColor(.aetherSilver)

            if let message = player.errorMessage ?? streamError {
                Text(message).font(.caption).foregroundColor(.red.opacity(0.9))
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.audio], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first, url.startAccessingSecurityScopedResource() else { return }
                player.play(AetherTrack(title: url.deletingPathExtension().lastPathComponent, url: url))
            case .failure:
                streamError = "The selected audio file could not be opened."
            }
        }
    }

    private func startStream() {
        streamError = nil
        guard let url = URL(string: streamURL), ["http", "https"].contains(url.scheme?.lowercased()) else {
            streamError = "Enter a valid HTTP or HTTPS audio stream URL."
            return
        }
        player.play(AetherTrack(title: "Online stream", artist: url.host ?? "Streaming service", url: url))
    }

    private func format(_ seconds: Double) -> String {
        guard seconds.isFinite else { return "0:00" }
        return String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60)
    }
}
