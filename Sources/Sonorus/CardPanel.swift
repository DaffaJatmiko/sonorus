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
    private var topLeft = NSPoint.zero
    private var cardSize = CGSize.zero
    private var resizing: (edges: ResizeEdges, mouse: NSPoint, frame: NSRect)?
    private var moving: (mouse: NSPoint, topLeft: NSPoint)?

    init(model: AppModel, settings: AppSettings) {
        self.settings = settings
        super.init(size: NSSize(width: 1, height: 1), content: EmptyView())
        hasShadow = true
        let content = NowPlayingView(
            model: model, settings: settings,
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
        // Without lyrics the card is as tall as what it shows, so only its width changes.
        ResizeEdges(at: point, in: frame.size, edge: Self.border + 5, corner: 24, allowsHeight: settings.card.showsLyrics)
    }

    override func mouseMoved(with event: NSEvent) {
        guard resizing == nil, moving == nil else { return }
        Self.cursor(for: edges(at: event.locationInWindow)).set()
    }

    override func mouseExited(with event: NSEvent) {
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
            saveTopLeft()
            Self.cursor(for: edges(at: event.locationInWindow)).set()
        default:
            super.sendEvent(event)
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
