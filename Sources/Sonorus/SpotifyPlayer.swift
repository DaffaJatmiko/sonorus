import AppKit
import ScriptingBridge
import SonorusCore

/// Reads the Spotify app on this Mac through AppleScript. It needs no Spotify login.
actor SpotifyPlayer: MusicPlayer {
    nonisolated let name = "Spotify"
    private static let bundleID = "com.spotify.client"

    // Asking another app blocks until it answers, which a stuck app never does. A thread of its own
    // keeps that away from everything else.
    private let queue = DispatchSerialQueue(label: "Sonorus.SpotifyPlayer")
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private var track: Track?
    private var isAskingForPermission = false

    func read() -> PlayerReading {
        // Asking a closed app a question would open it.
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: Self.bundleID).first else {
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
        guard let spotify = SBApplication(processIdentifier: process) as (any SpotifyApplication)?,
              let state = spotify.playerState, state != .stopped,
              let current = spotify.currentTrack, let id = current.id?(), !id.isEmpty
        else { return .nothingPlaying }

        // Every property is a separate question to Spotify, so the details are only read once per song.
        if track?.id != id {
            track = Track(
                id: id,
                title: current.name ?? "",
                artist: current.artist ?? "",
                album: current.album ?? "",
                duration: TimeInterval(current.duration ?? 0) / 1000 // Spotify answers in milliseconds.
            )
        }
        guard let track, !track.title.isEmpty, let position = spotify.playerPosition else { return .nothingPlaying }
        return .playback(Playback(track: track, isPlaying: state == .playing, position: position, measuredAt: Date()))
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
        AppNotifications.stream(named: "com.spotify.client.PlaybackStateChanged")
    }
}

// The parts of Spotify's scripting interface used here. See Spotify.app/Contents/Resources/Spotify.sdef.

@objc private enum SpotifyPlayerState: UInt32 {
    case stopped = 0x6B505353 // 'kPSS'
    case playing = 0x6B505350 // 'kPSP'
    case paused = 0x6B505370 // 'kPSp'
}

@objc private protocol SpotifyTrack {
    @objc optional func id() -> String
    @objc optional var name: String { get }
    @objc optional var artist: String { get }
    @objc optional var album: String { get }
    @objc optional var duration: Int { get }
}

@objc private protocol SpotifyApplication {
    @objc optional var currentTrack: SpotifyTrack { get }
    @objc optional var playerState: SpotifyPlayerState { get }
    @objc optional var playerPosition: Double { get }
}

extension SBApplication: SpotifyApplication {}
extension SBObject: SpotifyTrack {}
