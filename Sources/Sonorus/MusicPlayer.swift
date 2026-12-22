import Foundation
import SonorusCore

enum PlayerCommand: Sendable {
    case previous, playPause, next
    /// Jumps to this many seconds into the song.
    case seek(to: TimeInterval)
}

/// Something that plays music.
protocol MusicPlayer: Sendable {
    var name: String { get }
    /// Asks the player what it is doing right now.
    func read() async -> PlayerReading
    /// The album cover of `track`, if it is still the one playing.
    func artwork(of track: Track) async -> Data?
    func perform(_ command: PlayerCommand) async
    /// Delivers a value whenever the player starts, stops or changes song.
    @MainActor func changes() -> AsyncStream<Void>
}
