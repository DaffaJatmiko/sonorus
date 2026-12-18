import Foundation
import Testing
@testable import SonorusCore

@Suite struct LyricsTests {
    @Test func readsTimedLines() throws {
        let lyrics = try #require(Lyrics(lrc: """
        [ar:Someone]
        [00:12.50] First line
        [01:02.345]Second line
        """))
        #expect(lyrics.lines == [LyricLine(start: 12.5, text: "First line"), LyricLine(start: 62.345, text: "Second line")])
    }

    @Test func repeatsALineWithSeveralStamps() throws {
        let lyrics = try #require(Lyrics(lrc: "[00:30.00][00:10.00] Chorus\n[00:20.00] Verse"))
        #expect(lyrics.lines.map(\.text) == ["Chorus", "Verse", "Chorus"])
        #expect(lyrics.lines.map(\.start) == [10, 20, 30])
    }

    @Test func keepsPausesAndDropsWordStamps() throws {
        let lyrics = try #require(Lyrics(lrc: "[00:01.00] <00:01.00> Hello <00:01.50> there\r\n[00:05.00]"))
        #expect(lyrics.lines.map(\.text) == ["Hello there", ""])
    }

    @Test(arguments: ["", "Just words\nwithout timing", "[ti:Song]", "[00:01.00]"])
    func rejectsTextWithNothingToShow(text: String) {
        #expect(Lyrics(lrc: text) == nil)
    }

    @Test func findsTheLineBeingSung() {
        let lyrics = Lyrics(lines: [LyricLine(start: 10, text: "a"), LyricLine(start: 20, text: "b")])
        #expect(lyrics.line(at: 9.99) == nil)
        #expect(lyrics.line(at: 10)?.text == "a")
        #expect(lyrics.line(at: 19.99)?.text == "a")
        #expect(lyrics.line(at: 500)?.text == "b")
        #expect(lyrics.nextStart(after: 0) == 10)
        #expect(lyrics.nextStart(after: 10) == 20)
        #expect(lyrics.nextStart(after: 20) == nil)
    }

    @Test func findsWhereTheLineBeingSungIs() {
        let lyrics = Lyrics(lines: [LyricLine(start: 10, text: "a"), LyricLine(start: 20, text: "a")])
        #expect(lyrics.lineIndex(at: 5) == nil)
        #expect(lyrics.lineIndex(at: 15) == 0)
        // Repeated lines are told apart by where they are.
        #expect(lyrics.lineIndex(at: 25) == 1)
    }
}

@Suite struct PlaybackTests {
    let start = Date(timeIntervalSinceReferenceDate: 0)
    let track = Track(id: "1", title: "T", artist: "A", album: "B", duration: 100)

    @Test func advancesOnlyWhilePlaying() {
        var playback = Playback(track: track, isPlaying: true, position: 5, measuredAt: start)
        #expect(playback.position(at: start + 3) == 8)
        playback.isPlaying = false
        #expect(playback.position(at: start + 3) == 5)
    }

    @Test func tellsAWobbleFromASeek() {
        let first = Playback(track: track, isPlaying: true, position: 5, measuredAt: start)
        func later(_ position: TimeInterval, playing: Bool = true, id: String = "1") -> Playback {
            var other = track
            other.id = id
            return Playback(track: other, isPlaying: playing, position: position, measuredAt: start + 2)
        }
        #expect(later(6.9).confirms(first))
        #expect(!later(30).confirms(first))
        #expect(!later(7, playing: false).confirms(first))
        #expect(!later(7, id: "2").confirms(first))
    }
}
