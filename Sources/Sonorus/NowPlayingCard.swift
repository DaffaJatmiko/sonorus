import AppKit
import SonorusCore
import SwiftUI

/// The song playing, in a card that floats in a corner. It uses the colours of the lyrics, and shows
/// whichever parts `options` asks for.
struct NowPlayingCard: View {
    let track: Track
    let playback: Playback?
    let artwork: Data?
    let style: LyricStyle
    let options: CardOptions
    var lyrics = CardLyrics.Content.none
    /// Nil in previews, where the buttons are only for show.
    var control: ((PlayerCommand) -> Void)?

    static let corner: CGFloat = 22
    /// The close button sits this far in from the card's top-left corner.
    static let closeInset: CGFloat = 8
    static let closeSize: CGFloat = 20

    private var seek: ((TimeInterval) -> Void)? {
        control.map { control in { control(.seek(to: $0)) } }
    }

    private var text: Color { style.textColor.color.opacity(style.textOpacity) }
    private var layout: CardLayout {
        CardLayout(width: options.width, height: options.height, showsLyrics: options.showsLyrics)
    }
    private var hasHeader: Bool {
        options.showsCover || options.showsTitle || options.showsArtist || options.showsAlbum
            || (layout == .compact && options.showsButtons)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if layout != .lyricsOnly, hasHeader { header }
            if options.showsLyrics {
                CardLyrics(content: lyrics, style: style, size: CardLayout.lyricSize(forWidth: options.width), onSeek: seek)
                    .frame(maxHeight: .infinity)
            }
            if layout != .lyricsOnly, options.showsProgress, let playback, track.duration > 0 {
                ProgressRow(playback: playback, duration: track.duration, onSeek: seek)
            }
            if layout == .full, options.showsButtons { buttons(small: false) }
        }
        .foregroundStyle(text)
        .padding(layout == .lyricsOnly ? 12 : 14)
        .animation(.smooth(duration: 0.3), value: layout)
        .frame(width: options.width, alignment: .leading)
        .frame(height: options.showsLyrics ? options.height : nil)
        .background(style.backgroundColor.color.opacity(style.backgroundOpacity), in: .rect(cornerRadius: Self.corner))
        .glassEffect(.clear, in: .rect(cornerRadius: Self.corner))
        .environment(\.colorScheme, .dark)
    }

    private var header: some View {
        let isCompact = layout == .compact
        return HStack(spacing: isCompact ? 10 : 12) {
            if options.showsCover { cover(side: isCompact ? 38 : 54) }
            VStack(alignment: .leading, spacing: 2) {
                if options.showsTitle {
                    HStack(spacing: 5) {
                        Text(track.title).font(.system(size: isCompact ? 13 : 14, weight: .semibold))
                        if playback?.isPlaying == false {
                            Image(systemName: "pause.fill").font(.system(size: 9)).opacity(0.7)
                        }
                    }
                }
                if options.showsArtist { Text(track.artist).font(.system(size: 12)).opacity(0.78) }
                if options.showsAlbum, !isCompact, !track.album.isEmpty {
                    Text(track.album).font(.system(size: 12)).opacity(0.55)
                }
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            if isCompact, options.showsButtons { buttons(small: true) }
        }
    }

    private func cover(side: CGFloat) -> some View {
        Group {
            if let artwork, let image = NSImage(data: artwork) {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    LinearGradient(colors: [.purple, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "music.note").font(.system(size: 20, weight: .semibold)).foregroundStyle(.white)
                }
            }
        }
        .frame(width: side, height: side)
        .clipShape(.rect(cornerRadius: side * 0.19))
        .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
        .accessibilityHidden(true)
    }

    /// A row of its own under everything, or small beside the song name in the compact layout.
    private func buttons(small: Bool) -> some View {
        HStack(spacing: small ? 2 : 34) {
            button(.previous, symbol: "backward.fill", size: small ? 11 : 15, label: "Previous", small: small)
            button(.playPause, symbol: playback?.isPlaying == true ? "pause.fill" : "play.fill", size: small ? 15 : 21,
                   label: playback?.isPlaying == true ? "Pause" : "Play", small: small)
            button(.next, symbol: "forward.fill", size: small ? 11 : 15, label: "Next", small: small)
        }
        .frame(maxWidth: small ? nil : .infinity)
    }

    private func button(_ command: PlayerCommand, symbol: String, size: CGFloat, label: String, small: Bool) -> some View {
        Button {
            control?(command)
        } label: {
            Image(systemName: symbol)
                .font(.system(size: size))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: small ? 24 : 34, height: 28)
                .contentShape(.rect)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label)
    }
}

/// Shrinks and dims what is pressed, so a click is felt even before the music app reacts.
private struct PressStyle: ButtonStyle {
    var scale: CGFloat = 0.84

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

/// A small round button that closes the card, where macOS puts close buttons: top left.
private struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(0.9))
                .frame(width: NowPlayingCard.closeSize, height: NowPlayingCard.closeSize)
                // Dark whatever the style, so it stands out on light cards and on the cover alike.
                .background(.black.opacity(0.5), in: .circle)
                .overlay(Circle().strokeBorder(.white.opacity(0.22), lineWidth: 0.5))
                .contentShape(.circle)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("Close the now-playing card")
        .help("Close the card. Bring it back from the Dock icon or the menu bar.")
    }
}

/// The song's lyrics scrolling along. The line being sung stays in the middle, bigger and bold; the
/// others get smaller and fainter the further they are from it, as in Apple Music and Spotify.
struct CardLyrics: View {
    enum Content: Equatable {
        case none
        case message(String)
        case lines([LyricLine], current: Int?, translation: String?)
    }

    let content: Content
    let style: LyricStyle
    /// The text size of the line being sung, which grows with the card.
    var size: CGFloat = 17
    /// Clicking a line jumps there, as in Spotify. Nil in previews.
    var onSeek: ((TimeInterval) -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        switch content {
        case .none:
            Color.clear
        case .message(let message):
            Text(message)
                .font(.system(size: 13))
                .opacity(0.6)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .lines(let lines, let current, let translation):
            GeometryReader { space in
                ScrollViewReader { scroller in
                    ScrollView(.vertical) {
                        VStack(spacing: size * 0.6) {
                            ForEach(lines.indices, id: \.self) { index in
                                let line = CardLyricLine(
                                    text: lines[index].text,
                                    translation: index == current ? translation : nil,
                                    distance: current.map { abs(index - $0) } ?? index + 1,
                                    style: style, size: size
                                )
                                Group {
                                    if let onSeek {
                                        // A tap rather than a button: a button would also fire at the end of
                                        // a drag, and keep the card from being moved by its lyrics.
                                        line.contentShape(.rect)
                                            .onTapGesture { onSeek(lines[index].start) }
                                            .accessibilityAddTraits(.isButton)
                                            .accessibilityHint("Plays the song from this line")
                                            .accessibilityAction { onSeek(lines[index].start) }
                                    } else {
                                        line
                                    }
                                }
                                .id(index)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        // Room above the first line and below the last, so they too can sit in the middle.
                        .padding(.vertical, space.size.height / 2)
                    }
                    .scrollIndicators(.never)
                    .scrollDisabled(true)
                    .mask {
                        LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.2),
                                               .init(color: .black, location: 0.8), .init(color: .clear, location: 1)],
                                       startPoint: .top, endPoint: .bottom)
                    }
                    .onAppear { scroller.scrollTo(current ?? 0, anchor: .center) }
                    .onChange(of: space.size) { scroller.scrollTo(current ?? 0, anchor: .center) }
                    .onChange(of: current) { _, now in
                        withAnimation(reduceMotion ? nil : .spring(duration: 0.6, bounce: 0.12)) {
                            scroller.scrollTo(now ?? 0, anchor: .center)
                        }
                    }
                }
            }
        }
    }
}

/// One line of the lyrics, styled by how far it is from the line being sung.
private struct CardLyricLine: View {
    let text: String
    let translation: String?
    /// 0 for the line being sung, 1 for the lines next to it, and so on.
    let distance: Int
    let style: LyricStyle
    let size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isCurrent: Bool { distance == 0 }

    var body: some View {
        VStack(spacing: size * 0.2) {
            Text(text.isEmpty ? "♪" : text)
                .modifier(LyricFont(style: style, size: isCurrent ? size : size * 0.8, weight: isCurrent ? .bold : .semibold))
            if let translation {
                Text(translation)
                    .font(style.font(size: size * 0.64, weight: .medium))
                    .opacity(0.8)
                    .transition(.opacity)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        // The next line stays sharp enough to read ahead; lines further away step back.
        .opacity(isCurrent ? 1 : distance == 1 ? 0.5 : 0.28)
        .blur(radius: distance >= 2 ? 0.6 : 0)
        .animation(reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.1), value: distance)
    }
}

/// A font whose size can be animated, so a line grows smoothly when its turn comes instead of jumping.
private struct LyricFont: ViewModifier, Animatable {
    let style: LyricStyle
    var size: CGFloat
    let weight: Font.Weight

    nonisolated var animatableData: CGFloat {
        get { size }
        set { size = newValue }
    }

    func body(content: Content) -> some View {
        content.font(style.font(size: size, weight: weight))
    }
}

/// How far into the song, ticking along by itself between readings from the player. Click or drag
/// the bar to jump; it thickens while held, as in Apple Music.
private struct ProgressRow: View {
    let playback: Playback
    let duration: TimeInterval
    var onSeek: ((TimeInterval) -> Void)?

    /// Where the bar is held, from 0 to 1. Kept a moment after letting go, until the player has
    /// jumped, so the bar doesn't spring back first.
    @State private var held: Double?
    @State private var isDragging = false
    @State private var letGo = 0

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { context in
            let position = held.map { $0 * duration } ?? min(playback.position(at: context.date), duration)
            VStack(spacing: 3) {
                GeometryReader { space in
                    Capsule().opacity(0.25)
                        .overlay(alignment: .leading) {
                            Capsule().frame(width: max(4, space.size.width * position / duration))
                        }
                        .frame(height: isDragging ? 7 : 4)
                        .frame(maxHeight: .infinity)
                        // Taller than the bar, so it is easy to hit.
                        .contentShape(.rect)
                        .highPriorityGesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { drag in
                                    isDragging = true
                                    held = min(max(drag.location.x / max(space.size.width, 1), 0), 1)
                                }
                                .onEnded { _ in
                                    isDragging = false
                                    if let held { onSeek?(held * duration) }
                                    letGo += 1
                                },
                            isEnabled: onSeek != nil
                        )
                        .animation(.spring(duration: 0.25), value: isDragging)
                }
                .frame(height: 12)
                HStack {
                    Text(Self.time(position))
                    Spacer()
                    Text("-" + Self.time(duration - position))
                }
                .font(.system(size: 10).monospacedDigit())
                .opacity(0.65)
            }
        }
        .onChange(of: playback) { if !isDragging { held = nil } }
        .task(id: letGo) {
            // In case the player didn't jump.
            guard letGo > 0 else { return }
            try? await Task.sleep(for: .seconds(1.5))
            if !isDragging { held = nil }
        }
        .accessibilityElement()
        .accessibilityLabel("\(Self.time(playback.position)) of \(Self.time(duration))")
    }

    private static func time(_ seconds: TimeInterval) -> String {
        let whole = Int(max(seconds, 0).rounded(.down))
        return "\(whole / 60):" + String(format: "%02d", whole % 60)
    }
}

/// The card in its floating window: shown while something is playing or paused, and while moving.
/// Reports its size, so the window can fit around it exactly and not block clicks next to it.
struct NowPlayingView: View {
    let model: AppModel
    let settings: AppSettings
    let pointer: CardPointer
    let onSize: (CGSize) -> Void
    /// Called as the card is dragged, then once more with true when it is let go.
    let onMove: (Bool) -> Void

    private static let placeholder = Track(id: "", title: "Now playing", artist: "Drag me anywhere", album: "", duration: 0)

    private var track: Track? {
        guard settings.card.showsAnything else { return nil }
        if let track = model.playback?.track, settings.showsNowPlaying || model.isMovingFloatingLine { return track }
        return model.isMovingFloatingLine ? Self.placeholder : nil
    }

    private var lyrics: CardLyrics.Content {
        switch model.lyricsStatus {
        case .loading: return .message("Looking for lyrics…")
        case .instrumental: return .message("Instrumental")
        case .notFound: return .message("No lyrics for this song")
        case .failed: return .message("Couldn't reach the lyrics database")
        case .synced(let lyrics):
            let current = model.currentLineIndex
            let translation = settings.showsTranslation ? current.flatMap { model.translation(of: lyrics.lines[$0].text) } : nil
            return .lines(lyrics.lines, current: current, translation: translation)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if let track {
                NowPlayingCard(
                    track: track, playback: model.playback, artwork: model.artwork, style: settings.style,
                    options: settings.card, lyrics: lyrics, control: model.control
                )
                .overlay {
                    if model.isMovingFloatingLine {
                        RoundedRectangle(cornerRadius: NowPlayingCard.corner)
                            .strokeBorder(.white.opacity(0.9), style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                    }
                    if pointer.isInside {
                        ResizeGrip()
                            .foregroundStyle(settings.style.textColor.color.opacity(0.55))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            .padding(7)
                            .transition(.opacity)
                        if !model.isMovingFloatingLine {
                            CloseButton { settings.showsNowPlaying = false }
                                .padding(NowPlayingCard.closeInset)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                                .transition(.opacity.combined(with: .scale(scale: 0.6)))
                        }
                    }
                }
                .contentShape(.rect(cornerRadius: NowPlayingCard.corner))
                .gesture(
                    DragGesture(minimumDistance: 3)
                        .onChanged { _ in onMove(false) }
                        .onEnded { _ in onMove(true) }
                )
                .padding(CardPanel.border)
                // macOS sends clicks on fully see-through pixels to the window behind. This is too faint to
                // see, but makes the border around the card, and its rounded corners, grabbable for resizing.
                .background(Color.black.opacity(0.012), in: .rect(cornerRadius: NowPlayingCard.corner + CardPanel.border))
                .transition(.opacity)
            }
        }
        .fixedSize()
        .onGeometryChange(for: CGSize.self) { $0.size } action: { onSize($0) }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .animation(LyricStyle.lineChange, value: track)
        .animation(LyricStyle.lineChange, value: model.artwork)
        .animation(.easeOut(duration: 0.2), value: pointer.isInside)
    }
}

/// Two short diagonal lines in the corner, the usual sign that something can be resized from there.
private struct ResizeGrip: View {
    var body: some View {
        Canvas { context, size in
            var lines = Path()
            for inset in [0.0, 5.0] {
                lines.move(to: CGPoint(x: size.width, y: inset))
                lines.addLine(to: CGPoint(x: inset, y: size.height))
            }
            context.stroke(lines, with: .foreground, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        }
        .frame(width: 10, height: 10)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
