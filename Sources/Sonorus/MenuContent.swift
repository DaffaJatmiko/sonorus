import AppKit
import SonorusCore
import SwiftUI

struct MenuContent: View {
    let model: AppModel
    @Bindable var settings: AppSettings
    let openSettings: (SettingsPage?) -> Void

    var body: some View {
        status
        Divider()
        Toggle("Floating Lyrics", isOn: $settings.showsFloatingLine)
        Button(model.isMovingFloatingLine ? "Done Moving" : "Move Lyrics") {
            model.isMovingFloatingLine.toggle()
        }
        .disabled(!settings.showsFloatingLine && !model.isMovingFloatingLine)
        Toggle("Menu Bar Lyrics", isOn: $settings.showsMenuBarLine)
        Toggle("Notch Lyrics", isOn: $settings.showsNotchLine)
        Toggle("Indonesian Translation", isOn: $settings.showsTranslation)
        Divider()
        Button("Settings…") { openSettings(nil) }
            .keyboardShortcut(",")
        Button("Quit Sonorus") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    @ViewBuilder private var status: some View {
        switch model.reading {
        case nil:
            Text("Connecting to \(model.playerName)…")
        case .notAnswering:
            Text("\(model.playerName) isn't answering")
            Text("Quit it and open it again")
        case .waitingForPermission:
            Text("Waiting for you to allow access to \(model.playerName)")
        case .notRunning:
            Text("\(model.playerName) isn't open")
        case .notAllowed:
            Text("Sonorus isn't allowed to see what \(model.playerName) is playing")
            Button("Open Automation Settings…") {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!)
            }
        case .nothingPlaying:
            Text("Nothing is playing")
        case .playback(let playback):
            Text(playback.track.title)
            Text(playback.track.artist)
            lyricsStatus
        }
    }

    @ViewBuilder private var lyricsStatus: some View {
        switch model.lyricsStatus {
        case .synced:
            if case .needsDownload(let language) = model.translation, model.downloadingLanguage == language {
                Text("Downloading \(language.name) to translate this song…")
            } else if case .needsDownload(let language) = model.translation {
                Button("Download \(language.name) to Translate This Song…") { openSettings(.translation) }
            }
        case .loading: Text("Looking for lyrics…")
        case .instrumental: Text("Instrumental")
        case .notFound: Text("No lyrics found")
        case .failed:
            Text("Couldn't reach the lyrics database")
            Button("Try Again") { model.retryLyrics() }
        }
    }
}
