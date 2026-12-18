import CoreGraphics

/// How much the now-playing card has room for, decided by its size like a web page's breakpoints.
/// The person's own choices of what to show still apply on top: a smaller layout only hides more.
public enum CardLayout: Equatable, Sendable {
    /// Cover, song, artist and album on top, lyrics, then progress and buttons below.
    case full
    /// A small cover with the song and artist, the buttons beside them, the lyrics and the progress.
    case compact
    /// Nothing but the lyrics.
    case lyricsOnly

    /// Below this height, or this width, there is only room for the lyrics.
    public static let lyricsOnlyBelow = CGSize(width: 250, height: 170)
    /// Below this height the top row gets smaller and the buttons move up into it.
    public static let compactBelowHeight: CGFloat = 290

    public init(width: CGFloat, height: CGFloat, showsLyrics: Bool) {
        // Without lyrics the card is only as tall as what it shows, so it always has room for it.
        guard showsLyrics else {
            self = .full
            return
        }
        if width < Self.lyricsOnlyBelow.width || height < Self.lyricsOnlyBelow.height {
            self = .lyricsOnly
        } else if height < Self.compactBelowHeight {
            self = .compact
        } else {
            self = .full
        }
    }

    /// Lyrics grow with the card's width: 17 points at the starting width of 320.
    public static func lyricSize(forWidth width: CGFloat) -> CGFloat {
        min(max(width * 17 / 320, 13), 34)
    }
}
