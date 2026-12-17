import Foundation
import SonorusCore

enum PlayerReading: Equatable, Sendable {
    case notRunning
    /// The player is open but doesn't reply.
    case notAnswering
    /// macOS is asking the person whether Sonorus may read the player.
    case waitingForPermission
    /// macOS has not allowed Sonorus to ask the player what it is playing.
    case notAllowed
    case nothingPlaying
    case playback(Playback)
}

/// An app that plays music. Spotify for now, Apple Music next.
protocol MusicPlayer: Sendable {
    var name: String { get }
    /// Asks the player what it is doing right now.
    func read() async -> PlayerReading
    /// Delivers a value whenever the player starts, stops or changes song.
    @MainActor func changes() -> AsyncStream<Void>
}
