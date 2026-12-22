import AppKit
import SwiftUI

/// Hangs below the notch. Hidden on Macs without one, and while a MacBook is closed.
final class NotchPanel: OverlayPanel {
    static let size = NSSize(width: 560, height: 170)

    private let model: AppModel
    private let settings: AppSettings

    init(model: AppModel, settings: AppSettings) {
        self.model = model
        self.settings = settings
        super.init(size: Self.size, content: EmptyView())
        place()
    }

    override func place() {
        guard let (screen, notch) = NSScreen.screens.lazy.compactMap({ screen in screen.notch.map { (screen, $0) } }).first else {
            orderOut(nil)
            return
        }
        contentView = NSHostingView(rootView: NotchLyricView(model: model, settings: settings, notch: notch.size))
        setFrame(NSRect(
            x: notch.midX - Self.size.width / 2,
            y: screen.frame.maxY - Self.size.height,
            width: Self.size.width,
            height: Self.size.height
        ), display: true)
        orderFrontRegardless()
    }
}

extension NSScreen {
    /// The area the notch covers, or nil if this screen has none.
    var notch: NSRect? {
        guard safeAreaInsets.top > 0, let left = auxiliaryTopLeftArea, let right = auxiliaryTopRightArea else { return nil }
        return NSRect(
            x: left.maxX, y: frame.maxY - safeAreaInsets.top,
            width: right.minX - left.maxX, height: safeAreaInsets.top
        )
    }
}

struct NotchLyricView: View {
    let model: AppModel
    let settings: AppSettings
    let notch: CGSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The panel has to fit between the menu bar and the top of the windows, so its size is fixed.
    private static let fontSize = 15.0

    /// The panel is always black like the notch, so dark or faint text would disappear.
    private var style: LyricStyle {
        var style = settings.style
        let color = style.textColor
        if 0.2126 * color.red + 0.7152 * color.green + 0.0722 * color.blue < 0.35 {
            style.textColor = LyricStyle.RGB(red: 1, green: 1, blue: 1)
        }
        style.textOpacity = max(style.textOpacity, 0.7)
        if style.textEffect == .shadow { style.textEffect = .none }
        return style
    }

    private var text: String? { settings.showsNotchLine ? model.visibleText : nil }

    var body: some View {
        VStack(spacing: 0) {
            if let text {
                VStack(spacing: 0) {
                    // The menu bar is a point taller than the notch. This closes the gap.
                    Color.black.frame(width: notch.width, height: notch.height + 2)
                    ZStack {
                        LyricText(
                            text: text, translation: model.visibleTranslation,
                            style: style, fontSize: Self.fontSize
                        )
                        .id(text)
                        .transition(.opacity)
                    }
                    .padding(EdgeInsets(top: 5, leading: 24, bottom: 10, trailing: 24))
                    .frame(minWidth: notch.width + 36)
                    .background(.black, in: .rect(cornerRadius: 18))
                }
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.6, anchor: .top)))
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .animation(LyricStyle.lineChange, value: text)
        .animation(LyricStyle.lineChange, value: model.visibleTranslation)
    }
}
