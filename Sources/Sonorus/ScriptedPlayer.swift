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
    private let trackArtwork: @Sendable (SBObject) -> Artwork?

    enum Artwork {
        case link(URL)
        case image(NSImage)
    }

    // Asking another app blocks until it answers, which a stuck app never does. A thread of its own
    // keeps that away from everything else.
    private let queue: DispatchSerialQueue
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private var track: Track?
    private var isAskingForPermission = false

    private init(
        name: String, bundleID: String, changeNotification: String,
        trackID: @escaping @Sendable (SBObject) -> String?,
        trackDuration: @escaping @Sendable (SBObject) -> TimeInterval?,
        trackArtwork: @escaping @Sendable (SBObject) -> Artwork?
    ) {
        self.name = name
        self.bundleID = bundleID
        self.changeNotification = changeNotification
        self.trackID = trackID
        self.trackDuration = trackDuration
        self.trackArtwork = trackArtwork
        queue = DispatchSerialQueue(label: "Sonorus.\(name)")
    }

    static func spotify() -> ScriptedPlayer {
        ScriptedPlayer(
            name: "Spotify",
            bundleID: "com.spotify.client",
            changeNotification: "com.spotify.client.PlaybackStateChanged",
            trackID: { ($0 as any SpotifyTrack).id?() },
            // In milliseconds, although Spotify's own description of it says seconds.
            trackDuration: { ($0 as any SpotifyTrack).duration.map { TimeInterval($0) / 1000 } },
            // Spotify still hands out some links without https, which macOS refuses to load.
            trackArtwork: { track in
                guard var link = (track as any SpotifyTrack).artworkUrl.flatMap(URLComponents.init(string:)) else { return nil }
                link.scheme = "https"
                return link.url.map { .link($0) }
            }
        )
    }

    static func appleMusic() -> ScriptedPlayer {
        ScriptedPlayer(
            name: "Music",
            bundleID: "com.apple.Music",
            changeNotification: "com.apple.Music.playerInfo",
            trackID: { ($0 as any AppleMusicTrack).persistentID },
            trackDuration: { ($0 as any AppleMusicTrack).duration },
            trackArtwork: { track in
                let first = (track as any AppleMusicTrack).artworks?().firstObject as? SBObject
                return (first.flatMap { ($0 as any MusicArtwork).data }).map { .image($0) }
            }
        )
    }

    func perform(_ command: PlayerCommand) {
        guard let player = connectedPlayer() else { return }
        switch command {
        case .previous: player.previousTrack?()
        case .playPause: player.playpause?()
        case .next: player.nextTrack?()
        case .seek(let position): player.setPlayerPosition?(max(0, position))
        }
    }

    /// The app, if it is open and Sonorus may already talk to it.
    private func connectedPlayer() -> (any ScriptedApplication)? {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first,
              permission(for: app.processIdentifier, askIfNeeded: false) == noErr
        else { return nil }
        return SBApplication(processIdentifier: app.processIdentifier)
    }

    func artwork(of track: Track) async -> Data? {
        guard let player = connectedPlayer(), let current = player.currentTrack, trackID(current) == track.id
        else { return nil }
        switch trackArtwork(current) {
        case .link(let link):
            guard let (data, _) = try? await URLSession.shared.data(from: link) else { return nil }
            return NSImage(data: data).flatMap(Self.thumbnail)
        case .image(let image):
            return Self.thumbnail(image)
        case nil:
            return nil
        }
    }

    /// Covers can be thousands of pixels wide. The card only needs a small one.
    private static func thumbnail(_ image: NSImage) -> Data? {
        let side = 240
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        image.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
        NSGraphicsContext.restoreGraphicsState()
        return bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.85])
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
    @objc optional func setPlayerPosition(_ position: Double)
    @objc optional func playpause()
    @objc optional func nextTrack()
    @objc optional func previousTrack()
}

@objc private protocol ScriptedTrack {
    @objc optional var name: String { get }
    @objc optional var artist: String { get }
    @objc optional var album: String { get }
}

@objc private protocol SpotifyTrack {
    @objc optional func id() -> String
    @objc optional var duration: Int { get }
    @objc optional var artworkUrl: String { get }
}

@objc private protocol AppleMusicTrack {
    @objc optional var persistentID: String { get }
    @objc optional var duration: Double { get }
    @objc optional func artworks() -> SBElementArray
}

@objc private protocol MusicArtwork {
    @objc optional var data: NSImage { get }
}

extension SBApplication: ScriptedApplication {}
extension SBObject: ScriptedTrack, SpotifyTrack, AppleMusicTrack, MusicArtwork {}
