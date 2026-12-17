import AppKit
import SonorusCore
import SwiftUI

@main
struct SonorusApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: delegate.model, settings: delegate.settings, openSettings: delegate.settingsWindow.show)
        } label: {
            if delegate.settings.showsMenuBarLine, let text = delegate.model.menuBarText {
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
    let settings = AppSettings()
    lazy var settingsWindow = SettingsWindow(model: model, settings: settings)
    private var panel: FloatingPanel?
    private var notchPanel: NotchPanel?

    override init() {
        if CommandLine.arguments.contains("--demo") {
            model = AppModel(
                players: [DemoPlayer()], source: DemoLyrics(), translator: DemoTranslator(), settings: settings
            )
        } else {
            let folder = URL.applicationSupportDirectory.appending(path: "Sonorus/Lyrics")
            model = AppModel(
                players: [ScriptedPlayer.spotify(), ScriptedPlayer.appleMusic()],
                source: LyricsStore(source: LRCLIB(), folder: folder),
                translator: AppleTranslator(),
                settings: settings
            )
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let model = model
        let panel = FloatingPanel(content: FloatingLyricView(model: model, settings: settings)
            .onChange(of: model.isMovingFloatingLine) { [weak self] _, isMoving in
                self?.panel?.canBeMoved = isMoving
            }
            .onChange(of: settings.showsTranslation) { model.updateTranslation() })
        self.panel = panel
        panel.orderFrontRegardless()
        notchPanel = NotchPanel(model: model, settings: settings)
        model.start()
    }
}
