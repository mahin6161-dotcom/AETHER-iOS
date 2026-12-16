import SwiftUI

public struct OnlineSearchView: View {
    @StateObject private var service = YouTubeMusicService.shared
    @State private var query = ""
    @State private var results: [OnlineTrack] = []
    @State private var message: String?

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                TextField("Search YouTube Music", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { search() }
                Button("Search") { search() }.buttonStyle(.bordered).tint(.aetherWhite)
            }
            if service.isLoading { ProgressView().tint(.aetherWhite) }
            ForEach(results) { track in
                Button { play(track) } label: {
                    HStack(spacing: 12) {
                        AsyncImage(url: track.thumbnailURL) { image in image.resizable().scaledToFill() } placeholder: { Color.aetherDarkGrey }
                            .frame(width: 48, height: 48).clipShape(RoundedRectangle(cornerRadius: 6))
                        VStack(alignment: .leading) { Text(track.title).foregroundColor(.aetherWhite).lineLimit(1); Text(track.artist).font(.caption).foregroundColor(.aetherSilver).lineLimit(1) }
                        Spacer(); Image(systemName: "play.fill").foregroundColor(.aetherWhite)
                    }
                }
            }
            if let message { Text(message).font(.caption).foregroundColor(.red.opacity(0.9)) }
        }
        .padding(.horizontal)
    }

    private func search() { Task { results = await service.searchSongs(query); message = service.lastError } }

    private func play(_ track: OnlineTrack) {
        message = nil
        Task {
            do {
                let url = try await service.resolveAudioURL(videoID: track.id)
                MusicPlayer.shared.play(AetherTrack(title: track.title, artist: track.artist, url: url))
            } catch { message = error.localizedDescription }
        }
    }
}
