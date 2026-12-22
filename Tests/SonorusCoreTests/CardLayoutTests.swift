import SonorusCore
import Testing

@Suite struct CardLayoutTests {
    @Test func showsLessAsTheCardShrinks() {
        #expect(CardLayout(width: 320, height: 340, showsLyrics: true) == .full)
        #expect(CardLayout(width: 320, height: 240, showsLyrics: true) == .compact)
        #expect(CardLayout(width: 320, height: 120, showsLyrics: true) == .lyricsOnly)
        #expect(CardLayout(width: 220, height: 400, showsLyrics: true) == .lyricsOnly)
    }

    @Test func keepsEverythingWithoutLyrics() {
        #expect(CardLayout(width: 220, height: 100, showsLyrics: false) == .full)
    }

    @Test func growsTheLyricsWithTheWidth() {
        #expect(CardLayout.lyricSize(forWidth: 320) == 17)
        #expect(CardLayout.lyricSize(forWidth: 640) == 34)
        #expect(CardLayout.lyricSize(forWidth: 100) == 13)
        #expect(CardLayout.lyricSize(forWidth: 2000) == 34)
    }
}
