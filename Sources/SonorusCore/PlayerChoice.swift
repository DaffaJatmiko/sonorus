public enum PlayerReading: Equatable, Sendable {
    case notRunning
    /// The player is open but doesn't reply.
    case notAnswering
    /// macOS is asking the person whether Sonorus may read the player.
    case waitingForPermission
    /// macOS has not allowed Sonorus to ask the player what it is playing.
    case notAllowed
    case nothingPlaying
    case playback(Playback)

    var isPlaying: Bool {
        if case .playback(let playback) = self { playback.isPlaying } else { false }
    }

    /// How much it deserves to be shown when another player has something to say too.
    fileprivate var priority: Int {
        switch self {
        case .playback(let playback): playback.isPlaying ? 6 : 4
        case .waitingForPermission: 5
        case .notAnswering: 3
        case .notAllowed: 2
        case .nothingPlaying: 1
        case .notRunning: 0
        }
    }
}

/// Decides which music app to follow when several are open.
public struct PlayerChoice: Sendable {
    private let names: [String]
    private var readings: [String: PlayerReading] = [:]
    /// The name of the player to follow.
    public private(set) var current: String

    /// `names` must not be empty. The first one is followed until there is something to choose from.
    public init(names: [String]) {
        self.names = names
        current = names[0]
    }

    public subscript(name: String) -> PlayerReading? { readings[name] }

    public mutating func update(_ name: String, to reading: PlayerReading) {
        let startedPlaying = reading.isPlaying && readings[name]?.isPlaying != true
        readings[name] = reading
        // Pressing play somewhere says which music is meant, even if the other app plays on.
        if startedPlaying {
            current = name
            return
        }
        for other in names where priority(of: other) > priority(of: current) { current = other }
    }

    private func priority(of name: String) -> Int { readings[name]?.priority ?? -1 }
}
