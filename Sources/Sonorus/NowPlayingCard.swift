import AppKit
import SonorusCore
import SwiftUI

/// The song playing, in a card that floats in a corner. It uses the colours of the lyrics.
struct NowPlayingCard: View {
    let track: Track
    let playback: Playback?
    let artwork: Data?
    let style: LyricStyle

    static let width: CGFloat = 300
    static let height: CGFloat = 112
    /// Room around the card for its shadow and for dragging.
    static let panelSize = NSSize(width: width + 60, height: height + 60)
    private static let corner: CGFloat = 20

    private var text: Color { style.textColor.color.opacity(style.textOpacity) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                cover
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(track.title).font(.system(size: 13.5, weight: .semibold))
                        if playback?.isPlaying == false {
                            Image(systemName: "pause.fill").font(.system(size: 9)).opacity(0.7)
                        }
                    }
                    Text(track.artist).font(.system(size: 12)).opacity(0.78)
                    if !track.album.isEmpty {
                        Text(track.album).font(.system(size: 12)).opacity(0.55)
                    }
                }
                .lineLimit(1)
                Spacer(minLength: 0)
            }
            if let playback, track.duration > 0 { ProgressRow(playback: playback, duration: track.duration) }
        }
        .foregroundStyle(text)
        .padding(12)
        .frame(width: Self.width)
        .background(style.backgroundColor.color.opacity(style.backgroundOpacity), in: .rect(cornerRadius: Self.corner))
        .glassEffect(.clear, in: .rect(cornerRadius: Self.corner))
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .combine)
    }

    private var cover: some View {
        Group {
            if let artwork, let image = NSImage(data: artwork) {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    LinearGradient(colors: [.purple, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "music.note").font(.system(size: 22, weight: .semibold)).foregroundStyle(.white)
                }
            }
        }
        .frame(width: 58, height: 58)
        .clipShape(.rect(cornerRadius: 10))
        .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
        .transition(.opacity)
    }
}

/// How far into the song, ticking along by itself between readings from the player.
private struct ProgressRow: View {
    let playback: Playback
    let duration: TimeInterval

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { context in
            let position = min(playback.position(at: context.date), duration)
            VStack(spacing: 3) {
                GeometryReader { space in
                    Capsule().opacity(0.25)
                        .overlay(alignment: .leading) {
                            Capsule().frame(width: max(4, space.size.width * position / duration))
                        }
                }
                .frame(height: 4)
                HStack {
                    Text(Self.time(position))
                    Spacer()
                    Text("-" + Self.time(duration - position))
                }
                .font(.system(size: 10).monospacedDigit())
                .opacity(0.65)
            }
        }
    }

    private static func time(_ seconds: TimeInterval) -> String {
        let whole = Int(seconds.rounded(.down))
        return "\(whole / 60):" + String(format: "%02d", whole % 60)
    }
}

/// The card in its floating window: shown while something is playing or paused, and while moving.
struct NowPlayingView: View {
    let model: AppModel
    let settings: AppSettings

    private static let placeholder = Track(id: "", title: "Now playing", artist: "Drag me anywhere", album: "", duration: 0)

    private var track: Track? {
        if let track = model.playback?.track, settings.showsNowPlaying || model.isMovingFloatingLine { return track }
        return model.isMovingFloatingLine ? Self.placeholder : nil
    }

    var body: some View {
        ZStack {
            if let track {
                NowPlayingCard(track: track, playback: model.playback, artwork: model.artwork, style: settings.style)
                    .shadow(color: .black.opacity(0.2), radius: 14, y: 5)
                    .overlay {
                        if model.isMovingFloatingLine {
                            RoundedRectangle(cornerRadius: 20)
                                .strokeBorder(.white.opacity(0.9), style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                        }
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(LyricStyle.lineChange, value: track)
        .animation(LyricStyle.lineChange, value: model.artwork)
    }
}
