import AppKit
import SwiftUI

/// The window around the now-playing card. It is exactly as big as the card, because the card's
/// buttons make it clickable and anything bigger would block clicks beside it.
///
/// While "Move" is on, dragging moves it and dragging its bottom-right corner resizes it. Its top-left
/// corner stays put when the card grows or shrinks.
final class CardPanel: OverlayPanel {
    private static let positionKey = "nowPlayingTopLeft"
    private static let margin: CGFloat = 14
    private static let resizeCorner: CGFloat = 28

    private let settings: AppSettings
    private var topLeft = NSPoint.zero
    private var cardSize = CGSize.zero
    private var drag: Drag?

    private enum Drag {
        case move(mouse: NSPoint, topLeft: NSPoint)
        case resize(mouse: NSPoint, width: Double, height: Double)
    }

    var canBeMoved = false {
        didSet {
            drag = nil
            updateClicks()
        }
    }

    init(model: AppModel, settings: AppSettings) {
        self.settings = settings
        super.init(size: NSSize(width: 1, height: 1), content: EmptyView())
        hasShadow = true
        let content = NowPlayingView(model: model, settings: settings) { [weak self] size in self?.fit(size) }
        let host = NSHostingView(rootView: content)
        // The card decides its own size, and the window follows it rather than the other way round.
        host.sizingOptions = []
        contentView = host
        place()
    }

    override func place() {
        if let saved = UserDefaults.standard.string(forKey: Self.positionKey).map(NSPointFromString),
           NSScreen.screens.contains(where: { $0.frame.contains(saved) }) {
            topLeft = saved
        } else if let screen = NSScreen.screens.first {
            topLeft = NSPoint(x: screen.visibleFrame.maxX - settings.card.width - Self.margin,
                              y: screen.visibleFrame.maxY - Self.margin)
        }
        applyFrame()
    }

    private func fit(_ size: CGSize) {
        cardSize = size
        applyFrame()
        updateClicks()
    }

    private func applyFrame() {
        let size = cardSize.width > 0 ? cardSize : CGSize(width: 1, height: 1)
        setFrame(NSRect(x: topLeft.x, y: topLeft.y - size.height, width: size.width, height: size.height), display: true)
        invalidateShadow()
    }

    /// Clicks go through while the card is hidden, or has no buttons and isn't being moved.
    private func updateClicks() {
        ignoresMouseEvents = cardSize.width < 1 || !(canBeMoved || settings.card.showsButtons)
    }

    override func sendEvent(_ event: NSEvent) {
        guard canBeMoved else { return super.sendEvent(event) }
        let mouse = NSEvent.mouseLocation
        switch event.type {
        case .leftMouseDown:
            let point = event.locationInWindow
            let isOnCorner = point.x > frame.width - Self.resizeCorner && point.y < Self.resizeCorner
            drag = isOnCorner
                ? .resize(mouse: mouse, width: settings.card.width, height: settings.card.height)
                : .move(mouse: mouse, topLeft: topLeft)
        case .leftMouseDragged:
            switch drag {
            case .move(let start, let startTopLeft):
                guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) else { return }
                let area = screen.visibleFrame
                var next = NSPoint(x: startTopLeft.x + mouse.x - start.x, y: startTopLeft.y + mouse.y - start.y)
                next.x = min(max(next.x, area.minX), area.maxX - frame.width)
                next.y = min(max(next.y, area.minY + frame.height), area.maxY)
                topLeft = next
                applyFrame()
            case .resize(let start, let width, let height):
                settings.card.width = (width + mouse.x - start.x).clamped(to: CardOptions.widths)
                // Dragging down makes it taller. Without lyrics the card is as tall as what it shows.
                if settings.card.showsLyrics {
                    settings.card.height = (height + start.y - mouse.y).clamped(to: CardOptions.heights)
                }
            case nil:
                break
            }
        case .leftMouseUp:
            if case .move = drag {
                UserDefaults.standard.set(NSStringFromPoint(topLeft), forKey: Self.positionKey)
            }
            drag = nil
        default:
            super.sendEvent(event)
        }
    }
}

private extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double { min(max(self, range.lowerBound), range.upperBound) }
}
