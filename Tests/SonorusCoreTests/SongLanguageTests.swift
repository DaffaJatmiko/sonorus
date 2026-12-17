import Testing
@testable import SonorusCore

@Suite struct SongLanguageTests {
    @Test(arguments: [
        (["City lights are humming low", "I left the window open for you", "Stay until the morning"], "en"),
        (["Lampu kota berdengung pelan", "Kubiarkan jendela terbuka untukmu", "Tinggallah bersamaku sampai pagi"], "id"),
        (["도시의 불빛이 낮게 울려", "너를 위해 창문을 열어 뒀어", "Oh yeah"], "ko"),
        (["街の明かりが静かに響く", "君のために窓を開けておいた"], "ja"),
    ])
    func recognisesTheLanguage(lines: [String], expected: String) {
        let lyrics = Lyrics(lines: lines.enumerated().map { LyricLine(start: Double($0.offset), text: $0.element) })
        #expect(lyrics.language?.languageCode?.identifier == expected)
    }

    @Test func isUnsureAboutNothing() {
        #expect(Lyrics(lines: [LyricLine(start: 0, text: "♪")]).language == nil)
    }
}
