import Foundation

/// https://lrclib.net, a free lyrics database that needs no account.
/// It is sent the title, artist, album and length of a song, and nothing else.
public struct LRCLIB: LyricsSource {
    public typealias Fetch = @Sendable (URLRequest) async throws -> (data: Data, status: Int)

    /// Two recordings of one song can differ by a few seconds. Beyond this the timing would be wrong.
    static let durationTolerance: TimeInterval = 3

    private let fetch: Fetch

    public init(fetch: @escaping Fetch = LRCLIB.overNetwork) {
        self.fetch = fetch
    }

    public static let overNetwork: Fetch = { request in
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    struct Record: Decodable {
        var trackName: String
        var duration: TimeInterval?
        var instrumental: Bool?
        var syncedLyrics: String?

        var result: LyricsResult? {
            if let syncedLyrics, Lyrics(lrc: syncedLyrics) != nil { return .synced(lrc: syncedLyrics) }
            return instrumental == true ? .instrumental : nil
        }
    }

    public func lyrics(for track: Track) async throws -> LyricsResult {
        let exact: Record? = try await get("/api/get", [
            "track_name": track.title,
            "artist_name": track.artist,
            "album_name": track.album,
            "duration": String(Int(track.duration.rounded())),
        ])
        if let result = exact?.result { return result }

        // The same song is often listed under another album, or without "- 2011 Remaster" in its title.
        let title = SongTitle.simplified(track.title)
        let found: [Record] = try await get("/api/search", [
            "track_name": title,
            "artist_name": track.artist,
        ]) ?? []
        return Self.bestMatch(in: found, title: title, duration: track.duration) ?? .notFound
    }

    static func bestMatch(in records: [Record], title: String, duration: TimeInterval) -> LyricsResult? {
        let wanted = SongTitle.comparable(title)
        return records
            .compactMap { record -> (result: LyricsResult, distance: TimeInterval)? in
                guard let result = record.result, let length = record.duration else { return nil }
                let name = SongTitle.comparable(SongTitle.simplified(record.trackName))
                let distance = abs(length - duration)
                guard name == wanted, distance <= durationTolerance else { return nil }
                return (result, distance)
            }
            .min { $0.distance < $1.distance }?
            .result
    }

    /// Returns nil when LRCLIB answers that it has no such song.
    private func get<Value: Decodable>(_ path: String, _ query: [String: String]) async throws -> Value? {
        var components = URLComponents(string: "https://lrclib.net")!
        components.path = path
        components.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        // URLComponents leaves "+" alone, but servers read it as a space.
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")

        var request = URLRequest(url: components.url!, timeoutInterval: 15)
        request.setValue("macos-lyrics-app/0.1", forHTTPHeaderField: "User-Agent")
        let (data, status) = try await fetch(request)
        switch status {
        case 200: return try JSONDecoder().decode(Value.self, from: data)
        case 404: return nil
        default: throw URLError(.badServerResponse)
        }
    }
}

enum SongTitle {
    /// Drops the parts of a title that streaming apps add: "Yellow - 2011 Remaster" is "Yellow", and
    /// "Stay (feat. Someone)" is "Stay".
    static func simplified(_ title: String) -> String {
        let suffix = /\s+[-–]\s+[^-–]*\b(remaster(ed)?|version|edit|mix|mono|stereo|live|from|feat\.?|ft\.?|with)\b.*$/.ignoresCase()
        let bracket = /\s*[(\[](feat\.?|ft\.?|with|remaster(ed)?|\d{4} remaster(ed)?|from)\b[^)\]]*[)\]]/.ignoresCase()
        let result = title.replacing(bracket, with: "").replacing(suffix, with: "").trimmingCharacters(in: .whitespaces)
        return result.isEmpty ? title : result
    }

    /// Ignores capitals, accents and punctuation.
    static func comparable(_ title: String) -> String {
        String(title.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .filter { $0.isLetter || $0.isNumber })
    }
}
