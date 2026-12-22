import Foundation

/// What the now-playing card shows, and how big it is.
struct CardOptions: Equatable {
    var showsLyrics = true
    var showsCover = true
    var showsTitle = true
    var showsArtist = true
    var showsAlbum = true
    var showsProgress = true
    var showsButtons = true
    var width = 320.0
    /// Only used while the card shows lyrics. Without them it is as tall as what it shows.
    var height = 340.0

    /// Small enough for a single line of lyrics, large enough to read from across the room.
    static let widths = 200.0...720.0
    static let heights = 90.0...900.0

    var showsAnything: Bool {
        showsLyrics || showsCover || showsTitle || showsArtist || showsAlbum || showsProgress || showsButtons
    }
}

// Saved with a default for everything missing, so adding an option later doesn't reset the others.
extension CardOptions: Codable {
    private enum CodingKeys: CodingKey {
        case showsLyrics, showsCover, showsTitle, showsArtist, showsAlbum, showsProgress, showsButtons, width, height
    }

    init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        func flag(_ key: CodingKeys, _ fallback: Bool) -> Bool { (try? saved.decodeIfPresent(Bool.self, forKey: key)) ?? fallback }
        showsLyrics = flag(.showsLyrics, showsLyrics)
        showsCover = flag(.showsCover, showsCover)
        showsTitle = flag(.showsTitle, showsTitle)
        showsArtist = flag(.showsArtist, showsArtist)
        showsAlbum = flag(.showsAlbum, showsAlbum)
        showsProgress = flag(.showsProgress, showsProgress)
        showsButtons = flag(.showsButtons, showsButtons)
        width = (try? saved.decodeIfPresent(Double.self, forKey: .width)) ?? width
        height = (try? saved.decodeIfPresent(Double.self, forKey: .height)) ?? height
    }
}
