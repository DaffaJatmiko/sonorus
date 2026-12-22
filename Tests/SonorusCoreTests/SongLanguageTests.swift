import Testing
@testable import SonorusCore

@Suite struct SongLanguageTests {
    private func lyrics(_ lines: [String]) -> Lyrics {
        Lyrics(lines: lines.enumerated().map { LyricLine(start: Double($0.offset), text: $0.element) })
    }

    @Test(arguments: [
        (["City lights are humming low", "I left the window open for you", "Stay until the morning"], "en"),
        (["Lampu kota berdengung pelan", "Kubiarkan jendela terbuka untukmu", "Tinggallah bersamaku sampai pagi"], "id"),
        (["도시의 불빛이 낮게 울려", "너를 위해 창문을 열어 뒀어", "Oh yeah"], "ko"),
        (["街の明かりが静かに響く", "君のために窓を開けておいた"], "ja"),
    ])
    func recognisesTheLanguage(lines: [String], expected: String) {
        #expect(lyrics(lines).language?.languageCode?.identifier == expected)
    }

    @Test func isUnsureAboutNothing() {
        #expect(Lyrics(lines: [LyricLine(start: 0, text: "♪")]).language == nil)
    }

    /// K-pop mixes Korean and English, even within a line. Read as one text, such a song looked English,
    /// and its Korean was left untranslated.
    @Test func givesEachLineOfAMixedSongItsOwnLanguage() {
        let song = lyrics([
            "도시의 불빛이 낮게 울려 (I just wanna be free, free, free)",
            "너를 위해 창문을 열어 뒀어",
            "I just wanna be free, free, free",
            "Oh yeah, tell me what you want, tell me what you need",
            "Don't care what they say, I'm doing it my way",
            "Everybody look at me, I'm shining like the sun tonight",
            "♪",
        ])
        let languages = song.lineLanguages.mapValues { $0.languageCode?.identifier }
        #expect(languages["도시의 불빛이 낮게 울려 (I just wanna be free, free, free)"] == "ko")
        #expect(languages["너를 위해 창문을 열어 뒀어"] == "ko")
        #expect(languages["I just wanna be free, free, free"] == "en")
        // Alone, this short line reads as Dutch.
        #expect(languages["Oh yeah, tell me what you want, tell me what you need"] == "en")
        #expect(languages["♪"] == nil)
    }

    /// "Ya" is Indonesian for yes, so sung sounds like "ah ya ya" read as Indonesian. Read together with
    /// the song's English lines, they made all of them look Indonesian, and nothing was translated.
    @Test func doesNotLetSungSoundsDecideTheLanguage() {
        let song = lyrics([
            "도시의 불빛이 낮게 울려",
            "너를 위해 창문을 열어 뒀어",
            "Ah ya ya ya ya (ha!) uh uh uh (hoo) ah ya ya ya ya",
            "(Ah ya ya, uh uh uh)",
            "(Ah ya ya)",
            "I'm gonna keep dancing",
            "Say what I want, do what I want",
            "You think that you know me? (you think that you know me?)",
            "Can't stop me now, I'm moving faster faster",
        ])
        let languages = song.lineLanguages.mapValues { $0.languageCode?.identifier }
        #expect(languages["I'm gonna keep dancing"] == "en")
        #expect(languages["(Ah ya ya)"] == "en")
        #expect(languages["도시의 불빛이 낮게 울려"] == "ko")
    }
}
