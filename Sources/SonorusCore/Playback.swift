import Foundation

public struct Track: Hashable, Sendable {
    public var id: String
    public var title: String
    public var artist: String
    public var album: String
    /// In seconds.
    public var duration: TimeInterval

    public init(id: String, title: String, artist: String, album: String, duration: TimeInterval) {
        self.id = id
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
    }
}

/// What a player reported at one moment. The position at any later moment is worked out from it,
/// so the player only needs to be asked now and then.
public struct Playback: Equatable, Sendable {
    public var track: Track
    public var isPlaying: Bool
    public var position: TimeInterval
    public var measuredAt: Date

    public init(track: Track, isPlaying: Bool, position: TimeInterval, measuredAt: Date) {
        self.track = track
        self.isPlaying = isPlaying
        self.position = position
        self.measuredAt = measuredAt
    }

    public func position(at date: Date) -> TimeInterval {
        isPlaying ? max(0, position + date.timeIntervalSince(measuredAt)) : position
    }

    /// Whether this reading only confirms what `earlier` already predicted. Players report positions
    /// that wobble by a few hundredths of a second, and following every wobble would make the lyrics
    /// flick back a line whenever a reading lands next to a line change.
    public func confirms(_ earlier: Playback, tolerance: TimeInterval = 0.25) -> Bool {
        track.id == earlier.track.id
            && isPlaying == earlier.isPlaying
            && abs(earlier.position(at: measuredAt) - position) < tolerance
    }
}
