import Foundation
import SonorusCore

/// Something that plays music.
protocol MusicPlayer: Sendable {
    var name: String { get }
    /// Asks the player what it is doing right now.
    func read() async -> PlayerReading
    /// Delivers a value whenever the player starts, stops or changes song.
    @MainActor func changes() -> AsyncStream<Void>
}
