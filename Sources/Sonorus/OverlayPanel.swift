import AppKit
import SwiftUI

/// A see-through window that stays above everything, on every desktop and over full-screen apps.
/// Clicks go through it to whatever is behind.
class OverlayPanel: NSPanel {
    init(size: NSSize, content: some View) {
        super.init(
            contentRect: NSRect(origin: .zero, size: size),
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
        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil
        )
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    // The empty parts of the window may hang off the edge of the screen or cover the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    /// Puts the window where it belongs on the screens there are now.
    func place() {}

    @objc private func screensChanged() { place() }
}
