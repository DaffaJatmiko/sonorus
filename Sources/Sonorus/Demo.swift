import Foundation
import SonorusCore

/// `Sonorus --demo` plays this made-up song in a loop, for working on the looks without any music.
struct DemoPlayer: MusicPlayer {
    let name = "Demo"
    private let start = Date()

    func read() async -> PlayerReading {
        let track = Track(id: "demo", title: "Night Bus", artist: "Sonorus", album: "Demo", duration: 24)
        let now = Date()
        let position = now.timeIntervalSince(start).truncatingRemainder(dividingBy: track.duration)
        return .playback(Playback(track: track, isPlaying: true, position: position, measuredAt: now))
    }

    func artwork(of track: Track) async -> Data? { nil }

    func perform(_ command: PlayerCommand) async {}

    func changes() -> AsyncStream<Void> { AsyncStream { $0.finish() } }
}

struct DemoLyrics: LyricsSource {
    func lyrics(for track: Track) async throws -> LyricsResult {
        .synced(lrc: """
        [00:02.00] City lights are humming low
        [00:05.00] I left the window open for you
        [00:08.00] Stay
        [00:10.00]
        [00:12.00] And if the driver asks us where we're going, tell them anywhere the morning hasn't found us yet
        [00:18.00] Anywhere at all
        """)
    }
}

struct DemoTranslator: LyricsTranslator {
    func isReady(_ language: Locale.Language) async -> Bool { true }

    func translate(_ lyrics: Lyrics) async -> LyricsTranslation {
        .translated([
            "City lights are humming low": "Lampu kota berdengung pelan",
            "I left the window open for you": "Kubiarkan jendela terbuka untukmu",
            "Stay": "Tinggallah",
            "And if the driver asks us where we're going, tell them anywhere the morning hasn't found us yet":
                "Dan jika sopir bertanya ke mana kita pergi, jawab saja ke mana pun pagi belum menemukan kita",
            "Anywhere at all": "Ke mana saja",
        ])
    }
}
