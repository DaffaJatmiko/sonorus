import AppKit
import SonorusCore
import SwiftUI

@main
struct SonorusApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: delegate.model, settings: delegate.settings, openSettings: delegate.settingsWindow.show(page:))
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
    private var nowPlayingPanel: CardPanel?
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
        let panel = FloatingPanel.lyrics(content: FloatingLyricView(model: model, settings: settings)
            .onChange(of: model.isMovingFloatingLine) { [weak self] _, isMoving in
                self?.panel?.canBeMoved = isMoving
            }
            .onChange(of: settings.showsTranslation) { model.updateTranslation() })
        self.panel = panel
        panel.orderFrontRegardless()
        let nowPlayingPanel = CardPanel(model: model, settings: settings)
        self.nowPlayingPanel = nowPlayingPanel
        nowPlayingPanel.orderFrontRegardless()
        notchPanel = NotchPanel(model: model, settings: settings)
        model.start()
        if settings.showsInDock { NSApp.setActivationPolicy(.regular) }
    }

    /// What right-clicking the Dock icon shows. macOS adds Quit on its own.
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        // The menu bar icon can be hidden when the menu bar is full, so the main switches are here too.
        let menu = NSMenu()
        menu.addItem(withTitle: "Now-Playing Card", action: #selector(toggleCard), keyEquivalent: "").state =
            settings.showsNowPlaying ? .on : .off
        menu.addItem(withTitle: "Floating Lyrics", action: #selector(toggleFloatingLine), keyEquivalent: "").state =
            settings.showsFloatingLine ? .on : .off
        menu.addItem(.separator())
        menu.addItem(withTitle: model.isMovingFloatingLine ? "Done Moving" : "Move Lyrics", action: #selector(toggleMoving), keyEquivalent: "")
        menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: "")
        return menu
    }

    @objc private func toggleCard() { settings.showsNowPlaying.toggle() }
    @objc private func toggleFloatingLine() { settings.showsFloatingLine.toggle() }
    @objc private func toggleMoving() { model.isMovingFloatingLine.toggle() }
    @objc private func showSettings() { settingsWindow.show() }

    /// The menu bar icon can be hidden when the menu bar is full, so opening Sonorus again (from
    /// Spotlight, Launchpad or Finder) shows the settings window instead.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        settingsWindow.show()
        return false
    }
}
