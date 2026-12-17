import Foundation
import Observation
import SonorusCore

/// Follows the music apps, finds the lyrics, and decides which line is showing.
@MainActor @Observable
final class AppModel {
    enum LyricsStatus: Equatable {
        case loading
        case synced(Lyrics)
        case instrumental
        case notFound
        case failed
    }

    private var choice: PlayerChoice
    private(set) var lyricsStatus = LyricsStatus.loading
    /// What to show right now, or nil to show nothing.
    private(set) var visibleText: String?

    var showsFloatingLine: Bool {
        didSet { UserDefaults.standard.set(showsFloatingLine, forKey: Self.showsFloatingLineKey) }
    }
    var isMovingFloatingLine = false
    var showsMenuBarLine: Bool {
        didSet { UserDefaults.standard.set(showsMenuBarLine, forKey: Self.showsMenuBarLineKey) }
    }

    @ObservationIgnored private let players: [any MusicPlayer]
    @ObservationIgnored private let source: any LyricsSource
    @ObservationIgnored private var lyricsTask: Task<Void, Never>?
    @ObservationIgnored private var lineTask: Task<Void, Never>?

    private static let showsFloatingLineKey = "showsFloatingLine"
    private static let showsMenuBarLineKey = "showsMenuBarLine"
    /// macOS hides a menu bar item completely when it doesn't fit, and there is little room beside the notch.
    private static let menuBarLimit = 36
    /// Lines appear slightly early, so they can be read as they are sung.
    private static let headStart: TimeInterval = 0.2
    /// Players normally answer within milliseconds.
    private static let answerTimeout = Duration.seconds(5)

    init(players: [any MusicPlayer], source: any LyricsSource) {
        self.players = players
        choice = PlayerChoice(names: players.map(\.name))
        self.source = source
        showsFloatingLine = UserDefaults.standard.object(forKey: Self.showsFloatingLineKey) as? Bool ?? true
        showsMenuBarLine = UserDefaults.standard.object(forKey: Self.showsMenuBarLineKey) as? Bool ?? true
    }

    /// The music app being followed.
    var playerName: String { choice.current }
    /// What it said last. Nil until it has first been asked.
    var reading: PlayerReading? { choice[choice.current] }

    var playback: Playback? {
        if case .playback(let playback) = reading { playback } else { nil }
    }

    /// The line for the menu bar, or nil to show only the icon.
    var menuBarText: String? {
        guard showsMenuBarLine, playback?.isPlaying == true else { return nil }
        return visibleText?.shortened(to: Self.menuBarLimit)
    }

    func start() {
        for player in players {
            Task {
                for await _ in player.changes() { await refresh(player) }
            }
            // Players don't announce a jump within a song, so they are also asked regularly.
            Task {
                while true {
                    await refresh(player)
                    let isFollowed = player.name == playerName && playback?.isPlaying == true
                    try? await Task.sleep(for: .seconds(isFollowed ? 2 : 5))
                }
            }
        }
    }

    func retryLyrics() {
        if let track = playback?.track { loadLyrics(for: track) }
    }

    private func refresh(_ player: any MusicPlayer) async {
        let timeout = Task {
            try await Task.sleep(for: Self.answerTimeout)
            note(.notAnswering, from: player.name)
        }
        let new = await player.read()
        timeout.cancel()
        note(new, from: player.name)
    }

    private func note(_ new: PlayerReading, from name: String) {
        let old = choice[name]
        if case .playback(let now) = new, case .playback(let before) = old, now.confirms(before) { return }
        guard new != old else { return }
        let followedTrack = playback?.track
        choice.update(name, to: new)
        if let track = playback?.track, track != followedTrack { loadLyrics(for: track) }
        followLines()
    }

    private func loadLyrics(for track: Track) {
        lyricsTask?.cancel()
        lyricsStatus = .loading
        lyricsTask = Task {
            let status = await findLyrics(for: track)
            guard !Task.isCancelled else { return }
            lyricsStatus = status
            followLines()
        }
    }

    private func findLyrics(for track: Track) async -> LyricsStatus {
        for pause in [2, 8, nil] as [Int?] {
            do {
                switch try await source.lyrics(for: track) {
                case .synced(let lrc): return Lyrics(lrc: lrc).map { .synced($0) } ?? .notFound
                case .instrumental: return .instrumental
                case .notFound: return .notFound
                }
            } catch {
                guard let pause, !Task.isCancelled else { break }
                try? await Task.sleep(for: .seconds(pause))
            }
        }
        return .failed
    }

    /// Shows the current line, then sleeps until the next one is due.
    private func followLines() {
        lineTask?.cancel()
        lineTask = Task {
            while !Task.isCancelled, let wait = showCurrentLine() {
                try? await Task.sleep(for: .seconds(wait))
            }
        }
    }

    /// What the person has to do before lyrics can show. The menu alone is too easy to miss.
    private var problem: String? {
        switch reading {
        case .notAnswering: "\(playerName) isn't answering. Quit it and open it again."
        case .waitingForPermission: "Click Allow so Sonorus can see what \(playerName) is playing"
        case .notAllowed: "Sonorus isn't allowed to read \(playerName). Click the music note in the menu bar to fix it."
        case nil, .notRunning, .nothingPlaying, .playback: nil
        }
    }

    /// Returns how long until the text changes, or nil if it won't by itself.
    private func showCurrentLine() -> TimeInterval? {
        guard let playback, playback.isPlaying else {
            visibleText = problem
            return nil
        }
        let songName = [playback.track.title, playback.track.artist].filter { !$0.isEmpty }.joined(separator: " – ")
        guard case .synced(let lyrics) = lyricsStatus else {
            visibleText = songName
            return nil
        }
        let position = playback.position(at: Date()) + Self.headStart
        switch lyrics.line(at: position)?.text {
        case nil: visibleText = songName
        case "": visibleText = "♪"
        case let text?: visibleText = text
        }
        return lyrics.nextStart(after: position).map { max($0 - position, 0.01) }
    }
}
