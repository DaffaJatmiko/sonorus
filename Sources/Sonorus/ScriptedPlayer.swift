import AppKit
import ScriptingBridge
import SonorusCore

/// Reads a music app on this Mac through AppleScript. It needs no login.
actor ScriptedPlayer: MusicPlayer {
    nonisolated let name: String
    private let bundleID: String
    private let changeNotification: String
    private let trackID: @Sendable (SBObject) -> String?
    private let trackDuration: @Sendable (SBObject) -> TimeInterval?

    // Asking another app blocks until it answers, which a stuck app never does. A thread of its own
    // keeps that away from everything else.
    private let queue: DispatchSerialQueue
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private var track: Track?
    private var isAskingForPermission = false

    private init(
        name: String, bundleID: String, changeNotification: String,
        trackID: @escaping @Sendable (SBObject) -> String?,
        trackDuration: @escaping @Sendable (SBObject) -> TimeInterval?
    ) {
        self.name = name
        self.bundleID = bundleID
        self.changeNotification = changeNotification
        self.trackID = trackID
        self.trackDuration = trackDuration
        queue = DispatchSerialQueue(label: "Sonorus.\(name)")
    }

    static func spotify() -> ScriptedPlayer {
        ScriptedPlayer(
            name: "Spotify",
            bundleID: "com.spotify.client",
            changeNotification: "com.spotify.client.PlaybackStateChanged",
            trackID: { ($0 as any SpotifyTrack).id?() },
            // In milliseconds, although Spotify's own description of it says seconds.
            trackDuration: { ($0 as any SpotifyTrack).duration.map { TimeInterval($0) / 1000 } }
        )
    }

    static func appleMusic() -> ScriptedPlayer {
        ScriptedPlayer(
            name: "Music",
            bundleID: "com.apple.Music",
            changeNotification: "com.apple.Music.playerInfo",
            trackID: { ($0 as any AppleMusicTrack).persistentID },
            trackDuration: { ($0 as any AppleMusicTrack).duration }
        )
    }

    func read() -> PlayerReading {
        // Asking a closed app a question would open it.
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first else {
            return .notRunning
        }
        // Spotify 1.3 never answers on macOS 26.3 when it is addressed by its bundle ID, only by process.
        let process = app.processIdentifier
        switch permission(for: process, askIfNeeded: false) {
        case noErr: break
        case OSStatus(procNotFound): return .notRunning
        case OSStatus(errAEEventWouldRequireUserConsent):
            askForPermission(for: process)
            return .waitingForPermission
        default: return .notAllowed
        }
        guard let player = SBApplication(processIdentifier: process) as (any ScriptedApplication)?,
              let state = player.playerState, state != .stopped,
              let current = player.currentTrack, let id = trackID(current), !id.isEmpty
        else { return .nothingPlaying }

        // Every property is a separate question to the app, so the details are only read once per song.
        if track?.id != id {
            let details = current as any ScriptedTrack
            track = Track(
                id: id,
                title: details.name ?? "",
                artist: details.artist ?? "",
                album: details.album ?? "",
                duration: trackDuration(current) ?? 0
            )
        }
        guard let found = track, !found.title.isEmpty, let position = player.playerPosition else {
            track = nil
            return .nothingPlaying
        }
        return .playback(Playback(track: found, isPlaying: state == .playing, position: position, measuredAt: Date()))
    }

    /// Shows macOS's question. That blocks until it is answered, so it happens away from `queue`.
    private func askForPermission(for process: pid_t) {
        guard !isAskingForPermission else { return }
        isAskingForPermission = true
        DispatchQueue.global().async {
            _ = self.permission(for: process, askIfNeeded: true)
            Task { await self.finishAsking() }
        }
    }

    private func finishAsking() { isAskingForPermission = false }

    private nonisolated func permission(for process: pid_t, askIfNeeded: Bool) -> OSStatus {
        let target = NSAppleEventDescriptor(processIdentifier: process)
        return AEDeterminePermissionToAutomateTarget(target.aeDesc, typeWildCard, typeWildCard, askIfNeeded)
    }

    @MainActor func changes() -> AsyncStream<Void> {
        AppNotifications.stream(named: changeNotification)
    }
}

// The parts of the apps' scripting interfaces used here. Music and Spotify share most of them.
// `sdef /Applications/Spotify.app` and `sdef /System/Applications/Music.app` print the full lists.

@objc private enum PlayerState: UInt32 {
    case stopped = 0x6B505353 // 'kPSS'
    case playing = 0x6B505350 // 'kPSP'
    case paused = 0x6B505370 // 'kPSp'
}

@objc private protocol ScriptedApplication {
    @objc optional var currentTrack: SBObject { get }
    @objc optional var playerState: PlayerState { get }
    @objc optional var playerPosition: Double { get }
}

@objc private protocol ScriptedTrack {
    @objc optional var name: String { get }
    @objc optional var artist: String { get }
    @objc optional var album: String { get }
}

@objc private protocol SpotifyTrack {
    @objc optional func id() -> String
    @objc optional var duration: Int { get }
}

@objc private protocol AppleMusicTrack {
    @objc optional var persistentID: String { get }
    @objc optional var duration: Double { get }
}

extension SBApplication: ScriptedApplication {}
extension SBObject: ScriptedTrack, SpotifyTrack, AppleMusicTrack {}
