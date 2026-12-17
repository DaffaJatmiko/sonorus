import Foundation

public enum LyricsResult: Equatable, Sendable, Codable {
    /// The original LRC text. `Lyrics(lrc:)` turns it into timed lines.
    case synced(lrc: String)
    case instrumental
    case notFound
}

/// Somewhere lyrics come from. Throws when it can't be reached, which is different from having no lyrics.
public protocol LyricsSource: Sendable {
    func lyrics(for track: Track) async throws -> LyricsResult
}
