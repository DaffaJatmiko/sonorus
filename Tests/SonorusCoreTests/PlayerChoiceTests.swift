import Foundation
import Testing
@testable import SonorusCore

@Suite struct PlayerChoiceTests {
    private var choice = PlayerChoice(names: ["Spotify", "Music"])

    private func song(playing: Bool) -> PlayerReading {
        let track = Track(id: "1", title: "T", artist: "A", album: "B", duration: 100)
        return .playback(Playback(track: track, isPlaying: playing, position: 0, measuredAt: Date()))
    }

    @Test mutating func followsTheOneThatPlays() {
        choice.update("Spotify", to: song(playing: false))
        #expect(choice.current == "Spotify")
        choice.update("Music", to: song(playing: true))
        #expect(choice.current == "Music")
    }

    @Test mutating func followsTheOneStartedLast() {
        choice.update("Music", to: song(playing: true))
        choice.update("Spotify", to: song(playing: true))
        #expect(choice.current == "Spotify")
        // Another report from the one that was already playing changes nothing.
        choice.update("Music", to: song(playing: true))
        #expect(choice.current == "Spotify")
        choice.update("Spotify", to: song(playing: false))
        #expect(choice.current == "Music")
    }

    @Test mutating func staysWithThePausedPlayer() {
        choice.update("Spotify", to: song(playing: false))
        choice.update("Music", to: song(playing: true))
        choice.update("Music", to: song(playing: false))
        #expect(choice.current == "Music")
        choice.update("Music", to: .notRunning)
        #expect(choice.current == "Spotify")
    }

    @Test mutating func problemsNeverCoverMusic() {
        choice.update("Spotify", to: .notAnswering)
        choice.update("Music", to: song(playing: true))
        choice.update("Spotify", to: .waitingForPermission)
        #expect(choice.current == "Music")
        choice.update("Music", to: song(playing: false))
        #expect(choice.current == "Spotify")
    }
}
