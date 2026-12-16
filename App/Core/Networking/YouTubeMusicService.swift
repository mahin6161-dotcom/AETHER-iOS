import Foundation

public struct OnlineTrack: Identifiable, Hashable {
    public let id: String
    public let title: String
    public let artist: String
    public let thumbnailURL: URL?

    public init(id: String, title: String, artist: String, thumbnailURL: URL? = nil) {
        self.id = id
        self.title = title
        self.artist = artist
        self.thumbnailURL = thumbnailURL
    }
}

public enum YouTubeMusicError: LocalizedError {
    case invalidResponse
    case unavailable(String)
    case noPlayableStream

    public var errorDescription: String? {
        switch self {
        case .invalidResponse: return "The music service returned an unreadable response."
        case .unavailable(let reason): return reason
        case .noPlayableStream: return "No playable audio stream was found for this track."
        }
    }
}

/// Guest-mode YouTube Music client. It uses the same public InnerTube endpoints as the Android app;
/// no account, API key, or personal server is required.
@MainActor
public final class YouTubeMusicService: ObservableObject {
    public static let shared = YouTubeMusicService()

    @Published public private(set) var isLoading = false
    @Published public private(set) var lastError: String?

    private let musicOrigin = URL(string: "https://music.youtube.com")!
    private var clientVersion = "1.20261031.09.00"
    private var visitorData: String?
    private var configLoadedAt: Date?

    private init() {}

    public func searchSongs(_ query: String) async -> [OnlineTrack] {
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return [] }
        isLoading = true
        lastError = nil
        defer { isLoading = false }
        do {
            try await loadPageConfigIfNeeded()
            let body: [String: Any] = [
                "context": ["client": [
                    "clientName": "WEB_REMIX",
                    "clientVersion": clientVersion,
                    "hl": "en",
                    "gl": Locale.current.regionCode ?? "US",
                    "visitorData": visitorData as Any
                ]],
                "query": clean,
                "params": "EgWKAQIIAWoKEAMQBBAJEAQ"
            ]
            let json = try await post(endpoint: "search", body: body, origin: musicOrigin)
            let tracks = parseSearchResults(json)
            if tracks.isEmpty { throw YouTubeMusicError.unavailable("No songs were found.") }
            return tracks
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            return []
        }
    }

    public func resolveAudioURL(videoID: String) async throws -> URL {
        let apps: [[String: Any]] = [
            ["name": "VISIONOS", "id": 101, "version": "1.02", "userAgent": "com.google.visionos.youtube/1.02 (Apple Vision Pro; visionOS 25.6)", "deviceMake": "Apple", "deviceModel": "RealityDevice14,1", "osName": "visionOS", "osVersion": "25.6.0"],
            ["name": "IOS", "id": 5, "version": "21.03.2", "userAgent": "com.google.ios.youtube/21.03.2 (iPhone; iOS 18.7)", "deviceMake": "Apple", "deviceModel": "iPhone16,2", "osName": "iPhone", "osVersion": "18.7.2"]
        ]
        var lastReason = ""
        for app in apps {
            do {
                let client: [String: Any] = [
                    "clientName": app["name"]!, "clientVersion": app["version"]!,
                    "deviceMake": app["deviceMake"]!, "deviceModel": app["deviceModel"]!,
                    "osName": app["osName"]!, "osVersion": app["osVersion"]!,
                    "hl": "en", "gl": Locale.current.regionCode ?? "US"
                ]
                var contextClient = client
                if let visitorData { contextClient["visitorData"] = visitorData }
                let body: [String: Any] = [
                    "context": ["client": contextClient, "user": ["lockedSafetyMode": false]],
                    "videoId": videoID,
                    "contentCheckOk": true,
                    "racyCheckOk": true,
                    "playbackContext": ["contentPlaybackContext": ["html5Preference": "HTML5_PREF_WANTS"]]
                ]
                let json = try await post(endpoint: "https://www.youtube.com/youtubei/v1/player?prettyPrint=false", body: body, origin: URL(string: "https://www.youtube.com")!, headers: [
                    "X-Youtube-Client-Name": "\(app["id"] as! Int)",
                    "X-Youtube-Client-Version": app["version"] as! String,
                    "User-Agent": app["userAgent"] as! String
                ])
                let status = (json["playabilityStatus"] as? [String: Any])?["status"] as? String
                guard status == "OK" else { lastReason = ((json["playabilityStatus"] as? [String: Any])?["reason"] as? String) ?? "Track unavailable"; continue }
                guard let streaming = json["streamingData"] as? [String: Any], let formats = streaming["adaptiveFormats"] as? [[String: Any]] else { continue }
                let candidates = formats.filter { ($0["mimeType"] as? String)?.hasPrefix("audio/") == true && $0["url"] as? String != nil && ($0["isDrc"] as? Bool) != true }
                    .sorted { lhs, rhs in
                        let lopus = (lhs["mimeType"] as? String)?.contains("opus") == true
                        let ropus = (rhs["mimeType"] as? String)?.contains("opus") == true
                        if lopus != ropus { return lopus }
                        return (lhs["bitrate"] as? Int ?? 0) > (rhs["bitrate"] as? Int ?? 0)
                    }
                if let value = candidates.first?["url"] as? String, let url = URL(string: value) { return url }
            } catch { lastReason = error.localizedDescription }
        }
        throw YouTubeMusicError.unavailable(lastReason.isEmpty ? YouTubeMusicError.noPlayableStream.localizedDescription : lastReason)
    }

    private func loadPageConfigIfNeeded() async throws {
        if let configLoadedAt, Date().timeIntervalSince(configLoadedAt) < 21_600 { return }
        var request = URLRequest(url: musicOrigin)
        request.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode ?? 0 < 400 else { return }
        let page = String(decoding: data, as: UTF8.self)
        if let version = firstCapture(#"INNERTUBE_CLIENT_VERSION\"\s*:\s*\"([0-9][0-9.]{4,40})\""#, in: page) { clientVersion = version }
        visitorData = firstCapture(#"VISITOR_DATA\"\s*:\s*\"([A-Za-z0-9%_=-]{8,2000})\""#, in: page)
        configLoadedAt = Date()
    }

    private func post(endpoint: String, body: [String: Any], origin: URL, headers: [String: String] = [:]) async throws -> [String: Any] {
        let url = endpoint.hasPrefix("http") ? URL(string: endpoint)! : URL(string: "\(origin.absoluteString)/youtubei/v1/\(endpoint)?prettyPrint=false")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: body.compactMapValues { $0 is NSNull ? nil : $0 })
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(origin.absoluteString, forHTTPHeaderField: "Origin")
        request.setValue(origin.absoluteString + "/", forHTTPHeaderField: "Referer")
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode), let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw YouTubeMusicError.invalidResponse }
        return json
    }

    private func firstCapture(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern), let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)), let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }

    private func parseSearchResults(_ json: [String: Any]) -> [OnlineTrack] {
        var output: [OnlineTrack] = []
        walk(json) { object in
            guard let renderer = object["musicResponsiveListItemRenderer"] as? [String: Any],
                  let videoID = ((renderer["playlistItemData"] as? [String: Any])?["videoId"] as? String) ?? watchID(renderer),
                  let columns = renderer["flexColumns"] as? [[String: Any]],
                  let title = runText(columns.first), !title.isEmpty else { return }
            let artist = columns.dropFirst().compactMap(runText).joined(separator: " · ")
            let thumbnail = (((renderer["thumbnail"] as? [String: Any])?["musicThumbnailRenderer"] as? [String: Any])?["thumbnail"] as? [String: Any])?["thumbnails"] as? [[String: Any]]
            let thumbURL = (thumbnail?.last?["url"] as? String).flatMap(URL.init(string:))
            if !output.contains(where: { $0.id == videoID }) { output.append(OnlineTrack(id: videoID, title: title, artist: artist.isEmpty ? "YouTube Music" : artist, thumbnailURL: thumbURL)) }
        }
        return output
    }

    private func watchID(_ renderer: [String: Any]) -> String? {
        guard let runs = (((renderer["flexColumns"] as? [[String: Any]])?.first?["musicResponsiveListItemFlexColumnRenderer"] as? [String: Any])?["text"] as? [String: Any])?["runs"] as? [[String: Any]] else { return nil }
        for run in runs { if let id = (((run["navigationEndpoint"] as? [String: Any])?["watchEndpoint"] as? [String: Any])?["videoId"] as? String) { return id } }
        return nil
    }

    private func runText(_ column: [String: Any]?) -> String? {
        let renderer = column?.values.compactMap { $0 as? [String: Any] }.first(where: { $0["text"] != nil })
        let runs = renderer?["text"] as? [String: Any]
        return (runs?["runs"] as? [[String: Any]])?.compactMap { $0["text"] as? String }.joined() ?? (runs?["simpleText"] as? String)
    }

    private func walk(_ value: Any, visit: ([String: Any]) -> Void) {
        if let object = value as? [String: Any] { visit(object); object.values.forEach { walk($0, visit: visit) } }
        else if let array = value as? [Any] { array.forEach { walk($0, visit: visit) } }
    }
}
