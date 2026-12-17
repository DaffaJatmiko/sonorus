import AppKit
import SonorusCore
import SwiftUI

@main
struct SonorusApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: delegate.model)
        } label: {
            if let text = delegate.model.menuBarText {
                Text(text)
            } else {
                Image(systemName: "music.note").accessibilityLabel("Sonorus")
            }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model: AppModel
    private var panel: FloatingPanel?

    override init() {
        if CommandLine.arguments.contains("--demo") {
            model = AppModel(player: DemoPlayer(), source: DemoLyrics())
        } else {
            let folder = URL.applicationSupportDirectory.appending(path: "Sonorus/Lyrics")
            model = AppModel(player: SpotifyPlayer(), source: LyricsStore(source: LRCLIB(), folder: folder))
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let model = model
        let panel = FloatingPanel(content: FloatingLyricView(model: model)
            .onChange(of: model.isMovingFloatingLine) { [weak self] _, isMoving in
                self?.panel?.canBeMoved = isMoving
            })
        self.panel = panel
        panel.orderFrontRegardless()
        model.start()
    }
}
