import Foundation
import Observation
import os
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
    /// Nil while there is nothing to translate, or it hasn't been looked at yet.
    private(set) var translation: LyricsTranslation?
    /// Which of the lyrics' lines is being sung, also while paused. Nil before the first line or without lyrics.
    private(set) var currentLineIndex: Int?
    /// The cover of the song playing, as image data. Nil while it loads or when there is none.
    private(set) var artwork: Data?
    /// A language macOS is downloading so this song can be translated.
    private(set) var downloadingLanguage: Locale.Language?

    var isMovingFloatingLine = false

    @ObservationIgnored private let players: [any MusicPlayer]
    @ObservationIgnored private let source: any LyricsSource
    @ObservationIgnored private let translator: any LyricsTranslator
    @ObservationIgnored private let settings: AppSettings
    @ObservationIgnored private var lyricsTask: Task<Void, Never>?
    @ObservationIgnored private var lineTask: Task<Void, Never>?
    @ObservationIgnored private var translationTask: Task<Void, Never>?
    @ObservationIgnored private var downloadTask: Task<Void, Never>?
    @ObservationIgnored private var artworkTask: Task<Void, Never>?

    private static let log = Logger(subsystem: "local.sonorus.app", category: "NowPlaying")
    /// macOS hides a menu bar item completely when it doesn't fit, and there is little room beside the notch.
    private static let menuBarLimit = 36
    /// Lines appear slightly early, so they can be read as they are sung.
    private static let headStart: TimeInterval = 0.2
    /// Players normally answer within milliseconds.
    private static let answerTimeout = Duration.seconds(5)

    init(players: [any MusicPlayer], source: any LyricsSource, translator: any LyricsTranslator, settings: AppSettings) {
        self.players = players
        choice = PlayerChoice(names: players.map(\.name))
        self.source = source
        self.translator = translator
        self.settings = settings
    }

    /// The music app being followed.
    var playerName: String { choice.current }
    /// What it said last. Nil until it has first been asked.
    var reading: PlayerReading? { choice[choice.current] }

    var playback: Playback? {
        if case .playback(let playback) = reading { playback } else { nil }
    }

    /// What belongs under `visibleText`.
    var visibleTranslation: String? {
        guard case .translated(let lines) = translation, let visibleText else { return nil }
        return lines[visibleText]
    }

    var lyrics: Lyrics? {
        if case .synced(let lyrics) = lyricsStatus { lyrics } else { nil }
    }

    /// The Indonesian for one line of the song, if it has been translated.
    func translation(of line: String) -> String? {
        guard case .translated(let lines) = translation else { return nil }
        return lines[line]
    }

    /// Previous, play/pause, next or a jump, sent to the music app being followed.
    func control(_ command: PlayerCommand) {
        guard let player = players.first(where: { $0.name == playerName }) else { return }
        Task {
            await player.perform(command)
            await refresh(player)
            // Players can report where they were for a moment after a jump or a song change.
            try? await Task.sleep(for: .milliseconds(400))
            await refresh(player)
        }
    }

    /// The line for the menu bar, or nil when there is none.
    var menuBarText: String? {
        guard playback?.isPlaying == true else { return nil }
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
        if let track = playback?.track, track != followedTrack {
            loadLyrics(for: track)
            loadArtwork(for: track)
        }
        followLines()
    }

    private func loadArtwork(for track: Track) {
        artworkTask?.cancel()
        artwork = nil
        guard let player = players.first(where: { $0.name == playerName }) else { return }
        artworkTask = Task {
            // Players sometimes switch songs a moment before they switch covers.
            for pause in [0.5, 2] {
                try? await Task.sleep(for: .seconds(pause))
                if Task.isCancelled { return }
                if let found = await player.artwork(of: track) {
                    guard !Task.isCancelled else { return }
                    artwork = found
                    Self.log.info("Loaded a cover from \(player.name, privacy: .public): \(found.count, privacy: .public) bytes")
                    return
                }
            }
            Self.log.info("\(player.name, privacy: .public) has no cover for this song")
        }
    }

    private func loadLyrics(for track: Track) {
        lyricsTask?.cancel()
        lyricsStatus = .loading
        translation = nil
        translationTask?.cancel()
        lyricsTask = Task {
            let status = await findLyrics(for: track)
            guard !Task.isCancelled else { return }
            lyricsStatus = status
            followLines()
            updateTranslation()
        }
    }

    /// Call this when translation was switched on or off, or a language was downloaded.
    func updateTranslation() {
        translationTask?.cancel()
        translation = nil
        guard settings.showsTranslation, case .synced(let lyrics) = lyricsStatus else { return }
        translationTask = Task {
            let result = await translator.translate(lyrics)
            guard !Task.isCancelled else { return }
            translation = result
        }
    }

    /// macOS keeps downloading after its download window closes, and says nothing when it's done, so
    /// this checks every few seconds and translates the song once the language is ready.
    func waitForDownload(of language: Locale.Language) {
        downloadTask?.cancel()
        downloadingLanguage = language
        downloadTask = Task {
            // Gives up after 15 minutes, in case the download was cancelled.
            for _ in 0..<180 {
                if await translator.isReady(language) { break }
                try? await Task.sleep(for: .seconds(5))
                if Task.isCancelled { return }
            }
            downloadingLanguage = nil
            updateTranslation()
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
        let position = (playback?.position(at: Date()) ?? 0) + Self.headStart
        let index = lyrics?.lineIndex(at: position)
        if index != currentLineIndex { currentLineIndex = index }
        guard let playback, playback.isPlaying else {
            visibleText = problem
            return nil
        }
        let songName = [playback.track.title, playback.track.artist].filter { !$0.isEmpty }.joined(separator: " – ")
        guard case .synced(let lyrics) = lyricsStatus else {
            visibleText = songName
            return nil
        }
        switch lyrics.line(at: position)?.text {
        case nil: visibleText = songName
        case "": visibleText = "♪"
        case let text?: visibleText = text
        }
        return lyrics.nextStart(after: position).map { max($0 - position, 0.01) }
    }
}
