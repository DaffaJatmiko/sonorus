import AppKit
import os
import SonorusCore
import SwiftUI

/// The window around the now-playing card. It handles the mouse like an ordinary window: drag the card
/// to move it, drag an edge or corner to resize it. It never takes the keyboard from the app you're in.
///
/// The window is exactly as big as the card, so clicks beside the card still reach whatever is behind.
/// Its top-left corner stays put when the card grows or shrinks by itself.
final class CardPanel: OverlayPanel {
    private static let log = Logger(subsystem: "local.sonorus.app", category: "Card")
    private static let positionKey = "nowPlayingTopLeft"
    private static let margin: CGFloat = 14
    /// An invisible strip around the card where dragging resizes it, as around ordinary windows.
    static let border: CGFloat = 6

    private let settings: AppSettings
    private let pointer = CardPointer()
    private var topLeft = NSPoint.zero
    private var cardSize = CGSize.zero
    private var resizing: (edges: ResizeEdges, mouse: NSPoint, frame: NSRect)?
    private var moving: (mouse: NSPoint, topLeft: NSPoint)?

    init(model: AppModel, settings: AppSettings) {
        self.settings = settings
        super.init(size: NSSize(width: 1, height: 1), content: EmptyView())
        hasShadow = true
        let content = NowPlayingView(
            model: model, settings: settings, pointer: pointer,
            onSize: { [weak self] size in self?.fit(size) },
            onMove: { [weak self] isDone in self?.move(isDone: isDone) }
        )
        let host = NSHostingView(rootView: content)
        // The card decides its own size, and the window follows it rather than the other way round.
        host.sizingOptions = []
        // Always on, so the resize pointer shows even though this window never becomes the active one.
        host.addTrackingArea(NSTrackingArea(
            rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self
        ))
        contentView = host
        place()
        Self.allowCursorChangesInBackground()
    }

    /// macOS only lets the app in front change the pointer, and Sonorus is never in front. This is the
    /// setting other menu bar utilities use to show resize pointers anyway. It isn't public, so it is
    /// looked up while running and simply skipped if a future macOS no longer has it.
    private static func allowCursorChangesInBackground() {
        typealias DefaultConnection = @convention(c) () -> Int32
        typealias SetProperty = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32
        let everything = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT
        guard let connection = dlsym(everything, "_CGSDefaultConnection"),
              let setProperty = dlsym(everything, "CGSSetConnectionProperty")
        else { return }
        let id = unsafeBitCast(connection, to: DefaultConnection.self)()
        _ = unsafeBitCast(setProperty, to: SetProperty.self)(id, id, "SetsCursorInBackground" as CFString, kCFBooleanTrue)
    }

    override func place() {
        if let saved = UserDefaults.standard.string(forKey: Self.positionKey).map(NSPointFromString),
           NSScreen.screens.contains(where: { $0.frame.contains(saved) }) {
            topLeft = saved
        } else if let screen = NSScreen.screens.first {
            topLeft = NSPoint(x: screen.visibleFrame.maxX - settings.card.width - Self.margin - Self.border,
                              y: screen.visibleFrame.maxY - Self.margin + Self.border)
        }
        applyFrame()
    }

    private func fit(_ size: CGSize) {
        cardSize = size
        applyFrame()
        // Clicks go through while the card is hidden.
        ignoresMouseEvents = size.width < 1
        // The pointer can't leave a card that disappears under it, so it wouldn't hear that it left.
        if size.width < 1 {
            pointer.isInside = false
            pointer.location = nil
        }
    }

    private func applyFrame() {
        let size = cardSize.width > 0 ? cardSize : CGSize(width: 1, height: 1)
        setFrame(NSRect(x: topLeft.x, y: topLeft.y - size.height, width: size.width, height: size.height), display: true)
        invalidateShadow()
    }

    private func saveTopLeft() {
        UserDefaults.standard.set(NSStringFromPoint(topLeft), forKey: Self.positionKey)
    }

    // MARK: Moving

    /// Called while the card is dragged by its body. Buttons keep working, because a click that
    /// doesn't move isn't a drag.
    private func move(isDone: Bool) {
        let mouse = NSEvent.mouseLocation
        if isDone {
            if moving != nil { saveTopLeft() }
            moving = nil
            return
        }
        let start = moving ?? (mouse, topLeft)
        moving = start
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) else { return }
        let area = screen.visibleFrame
        topLeft = NSPoint(
            x: min(max(start.topLeft.x + mouse.x - start.mouse.x, area.minX), area.maxX - frame.width),
            y: min(max(start.topLeft.y + mouse.y - start.mouse.y, area.minY + frame.height), area.maxY)
        )
        applyFrame()
    }

    // MARK: Resizing

    private func edges(at point: NSPoint) -> ResizeEdges {
        // The close button sits inside the top-left corner, which otherwise resizes.
        guard !closeButtonFrame.insetBy(dx: -3, dy: -3).contains(point) else { return [] }
        // Without lyrics the card is as tall as what it shows, so only its width changes.
        // Edges reach a little into the card, short of what it shows, which starts 14 points in.
        return ResizeEdges(at: point, in: frame.size, edge: Self.border + 12, corner: Self.border + 34,
                           allowsHeight: settings.card.showsLyrics)
    }

    /// Where the close button is, in the window's own coordinates, which start at the bottom left.
    private var closeButtonFrame: NSRect {
        let inset = Self.border + NowPlayingCard.closeInset, side = NowPlayingCard.closeSize
        return NSRect(x: inset, y: frame.height - inset - side, width: side, height: side)
    }

    override func mouseEntered(with event: NSEvent) {
        pointer.isInside = true
        pointer.location = location(of: event)
    }

    override func mouseMoved(with event: NSEvent) {
        pointer.location = location(of: event)
        guard resizing == nil, moving == nil else { return }
        Self.cursor(for: edges(at: event.locationInWindow)).set()
    }

    override func mouseExited(with event: NSEvent) {
        pointer.isInside = false
        pointer.location = nil
        if resizing == nil { NSCursor.arrow.set() }
    }

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            let edges = edges(at: event.locationInWindow)
            guard !edges.isEmpty else { return super.sendEvent(event) }
            resizing = (edges, NSEvent.mouseLocation, frame)
            Self.log.info("Resizing from edges \(edges.rawValue, privacy: .public)")
        case .leftMouseDragged where resizing != nil:
            guard let (edges, start, startFrame) = resizing else { return }
            let mouse = NSEvent.mouseLocation
            // The window is the card plus its border on each side.
            let extra = Self.border * 2
            let next = edges.resize(
                startFrame, by: CGVector(dx: mouse.x - start.x, dy: mouse.y - start.y),
                widths: (CardOptions.widths.lowerBound + extra)...(CardOptions.widths.upperBound + extra),
                heights: (CardOptions.heights.lowerBound + extra)...(CardOptions.heights.upperBound + extra)
            )
            topLeft = NSPoint(x: next.minX, y: next.maxY)
            settings.card.width = next.width - extra
            if edges.contains(.top) || edges.contains(.bottom) { settings.card.height = next.height - extra }
            // The card redraws at its new size and the window follows it in `fit`.
        case .leftMouseUp where resizing != nil:
            resizing = nil
            Self.log.info("Resized to \(self.frame.width, privacy: .public) × \(self.frame.height, privacy: .public)")
            saveTopLeft()
            Self.cursor(for: edges(at: event.locationInWindow)).set()
        case .scrollWheel:
            // A mouse wheel moves in lines, a trackpad in points.
            pointer.wheel += event.hasPreciseScrollingDeltas ? event.scrollingDeltaY : event.scrollingDeltaY * 12
        default:
            super.sendEvent(event)
        }
    }

    /// Where the pointer is, in the coordinates SwiftUI calls global: points from the card's top left.
    private func location(of event: NSEvent) -> CGPoint? {
        contentView.map { view in
            let point = view.convert(event.locationInWindow, from: nil)
            return CGPoint(x: point.x, y: view.isFlipped ? point.y : view.bounds.height - point.y)
        }
    }

    private static func cursor(for edges: ResizeEdges) -> NSCursor {
        let position: NSCursor.FrameResizePosition
        switch edges {
        case [.left, .top]: position = .topLeft
        case [.right, .top]: position = .topRight
        case [.left, .bottom]: position = .bottomLeft
        case [.right, .bottom]: position = .bottomRight
        case .left: position = .left
        case .right: position = .right
        case .top: position = .top
        case .bottom: position = .bottom
        default: return .arrow
        }
        return .frameResize(position: position, directions: .all)
    }
}

/// What the pointer is doing over the card, so the card can show where to grab it and what is under
/// the pointer, and scroll its lyrics.
@MainActor @Observable
final class CardPointer {
    var isInside = false
    /// Where the pointer is, from the card's top left, or nil when it isn't over the card.
    var location: CGPoint?
    /// How far the scroll wheel or trackpad has scrolled over the card, added up since it opened.
    var wheel: CGFloat = 0
}
