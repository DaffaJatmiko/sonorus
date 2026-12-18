import AppKit
import SwiftUI

/// A floating window that can be dragged while "Move" is on, and remembers where it was dropped.
/// It is larger than what it shows, so that can grow without the window resizing.
///
/// Dragging, with the snap to the middle of the screen, is adapted from Lyric Fever's FloatingPanel
/// by Avi Wadhwa (MIT, see THIRD_PARTY_NOTICES.md).
final class FloatingPanel: OverlayPanel {
    private static let snapDistance: CGFloat = 20

    private let positionKey: String
    private let snapsToMiddle: Bool
    /// Where the middle of the window goes on a screen when it has never been moved.
    private let startingPoint: (NSScreen) -> NSPoint

    private var drag: (mouse: NSPoint, origin: NSPoint)?

    /// While off, clicks go through to whatever is behind the lyrics.
    var canBeMoved = false {
        didSet {
            ignoresMouseEvents = !canBeMoved
            drag = nil
        }
    }

    init(size: NSSize, positionKey: String, snapsToMiddle: Bool,
         startingPoint: @escaping (NSScreen) -> NSPoint, content: some View) {
        self.positionKey = positionKey
        self.snapsToMiddle = snapsToMiddle
        self.startingPoint = startingPoint
        super.init(size: size, content: content)
        place()
    }

    /// The lyrics, near the bottom of the screen.
    static func lyrics(content: some View) -> FloatingPanel {
        FloatingPanel(size: NSSize(width: 800, height: 240), positionKey: "floatingLinePosition", snapsToMiddle: true,
                      startingPoint: { NSPoint(x: $0.visibleFrame.midX, y: $0.visibleFrame.minY + 90) }, content: content)
    }

    /// The now-playing card, in the top right corner.
    static func nowPlaying(content: some View) -> FloatingPanel {
        FloatingPanel(size: NowPlayingCard.panelSize, positionKey: "nowPlayingPosition", snapsToMiddle: false,
                      startingPoint: {
                          NSPoint(x: $0.visibleFrame.maxX - NowPlayingCard.width / 2 - 14,
                                  y: $0.visibleFrame.maxY - NowPlayingCard.height / 2 - 12)
                      }, content: content)
    }

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown where canBeMoved:
            drag = (NSEvent.mouseLocation, frame.origin)
        case .leftMouseDragged:
            guard let drag else { return }
            let mouse = NSEvent.mouseLocation
            var center = NSPoint(
                x: drag.origin.x + mouse.x - drag.mouse.x + frame.width / 2,
                y: drag.origin.y + mouse.y - drag.mouse.y + frame.height / 2
            )
            guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) else { return }
            center.y = min(max(center.y, screen.frame.minY + 30), screen.frame.maxY - 30)
            center.x = min(max(center.x, screen.frame.minX + 60), screen.frame.maxX - 60)
            if snapsToMiddle, abs(center.x - screen.frame.midX) < Self.snapDistance { center.x = screen.frame.midX }
            move(to: center)
        case .leftMouseUp:
            guard drag != nil else { return }
            drag = nil
            UserDefaults.standard.set(NSStringFromPoint(NSPoint(x: frame.midX, y: frame.midY)), forKey: positionKey)
        default:
            super.sendEvent(event)
        }
    }

    /// Goes back to where it was last dropped, or to its starting point on the main screen if that spot
    /// is on a screen that isn't connected.
    override func place() {
        if let saved = UserDefaults.standard.string(forKey: positionKey).map(NSPointFromString),
           NSScreen.screens.contains(where: { $0.frame.contains(saved) }) {
            move(to: saved)
        } else if let screen = NSScreen.screens.first {
            move(to: startingPoint(screen))
        }
    }

    private func move(to center: NSPoint) {
        setFrameOrigin(NSPoint(x: center.x - frame.width / 2, y: center.y - frame.height / 2))
    }
}
