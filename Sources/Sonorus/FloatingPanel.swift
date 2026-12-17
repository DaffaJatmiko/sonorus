import AppKit
import SwiftUI

/// A see-through window that stays above everything, on every desktop and over full-screen apps.
/// It is wider than the lyric inside it, so the lyric can grow without the window resizing.
///
/// Dragging, with the snap to the middle of the screen, is adapted from Lyric Fever's FloatingPanel
/// by Avi Wadhwa (MIT, see THIRD_PARTY_NOTICES.md).
final class FloatingPanel: NSPanel {
    private static let size = NSSize(width: 800, height: 240)
    private static let positionKey = "floatingLinePosition"
    private static let snapDistance: CGFloat = 20

    private var drag: (mouse: NSPoint, origin: NSPoint)?

    /// While off, clicks go through to whatever is behind the lyrics.
    var canBeMoved = false {
        didSet {
            ignoresMouseEvents = !canBeMoved
            drag = nil
        }
    }

    init(content: some View) {
        super.init(
            contentRect: NSRect(origin: .zero, size: Self.size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        ignoresMouseEvents = true
        contentView = NSHostingView(rootView: content)
        restorePosition()
        NotificationCenter.default.addObserver(
            self, selector: #selector(restorePosition),
            name: NSApplication.didChangeScreenParametersNotification, object: nil
        )
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    // The empty sides of the window may hang off the edge of the screen.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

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
            if abs(center.x - screen.frame.midX) < Self.snapDistance { center.x = screen.frame.midX }
            move(to: center)
        case .leftMouseUp:
            guard drag != nil else { return }
            drag = nil
            UserDefaults.standard.set(NSStringFromPoint(NSPoint(x: frame.midX, y: frame.midY)), forKey: Self.positionKey)
        default:
            super.sendEvent(event)
        }
    }

    /// Goes back to where it was last dropped, or near the bottom of the main screen if that spot is
    /// on a screen that isn't connected.
    @objc private func restorePosition() {
        if let saved = UserDefaults.standard.string(forKey: Self.positionKey).map(NSPointFromString),
           NSScreen.screens.contains(where: { $0.frame.contains(saved) }) {
            move(to: saved)
        } else if let screen = NSScreen.screens.first {
            move(to: NSPoint(x: screen.visibleFrame.midX, y: screen.visibleFrame.minY + 90))
        }
    }

    private func move(to center: NSPoint) {
        setFrameOrigin(NSPoint(x: center.x - frame.width / 2, y: center.y - frame.height / 2))
    }
}
