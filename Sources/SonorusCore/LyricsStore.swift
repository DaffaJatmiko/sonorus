import CryptoKit
import Foundation

/// Keeps every answer from `source` on disk, so a song that has been played before needs no network.
public actor LyricsStore: LyricsSource {
    struct Entry: Codable {
        var result: LyricsResult
        var savedAt: Date
    }

    /// A missing song may be added later, so "not found" is only remembered for a while.
    static let notFoundLifetime: TimeInterval = 3 * 24 * 60 * 60

    private let source: any LyricsSource
    private let folder: URL
    private let now: @Sendable () -> Date

    public init(source: any LyricsSource, folder: URL, now: @escaping @Sendable () -> Date = { Date() }) {
        self.source = source
        self.folder = folder
        self.now = now
    }

    public func lyrics(for track: Track) async throws -> LyricsResult {
        let file = file(for: track)
        if let entry = try? JSONDecoder().decode(Entry.self, from: Data(contentsOf: file)), isFresh(entry) {
            return entry.result
        }
        let result = try await source.lyrics(for: track)
        // Failing to save only means asking again next time.
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? JSONEncoder().encode(Entry(result: result, savedAt: now())).write(to: file, options: .atomic)
        return result
    }

    private func isFresh(_ entry: Entry) -> Bool {
        entry.result != .notFound || now().timeIntervalSince(entry.savedAt) < Self.notFoundLifetime
    }

    /// Named after the song rather than the player's ID, so Spotify and Apple Music share saved lyrics.
    private func file(for track: Track) -> URL {
        let song = [track.artist.lowercased(), track.title.lowercased(), String(Int(track.duration.rounded()))]
        let digest = SHA256.hash(data: Data(song.joined(separator: "\n").utf8))
        return folder.appending(path: digest.map { String(format: "%02x", $0) }.joined() + ".json")
    }
}
