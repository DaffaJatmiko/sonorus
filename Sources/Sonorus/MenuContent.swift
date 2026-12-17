import AppKit
import SonorusCore
import SwiftUI

struct MenuContent: View {
    @Bindable var model: AppModel

    var body: some View {
        status
        Divider()
        Toggle("Floating Lyrics", isOn: $model.showsFloatingLine)
        Button(model.isMovingFloatingLine ? "Done Moving" : "Move Lyrics") {
            model.isMovingFloatingLine.toggle()
        }
        .disabled(!model.showsFloatingLine && !model.isMovingFloatingLine)
        Toggle("Menu Bar Lyrics", isOn: $model.showsMenuBarLine)
        Divider()
        Button("Quit Sonorus") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    @ViewBuilder private var status: some View {
        switch model.reading {
        case nil:
            Text("Connecting to \(model.player.name)…")
        case .notAnswering:
            Text("\(model.player.name) isn't answering")
            Text("Quit it and open it again")
        case .waitingForPermission:
            Text("Waiting for you to allow access to \(model.player.name)")
        case .notRunning:
            Text("\(model.player.name) isn't open")
        case .notAllowed:
            Text("Sonorus isn't allowed to see what \(model.player.name) is playing")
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
        case .synced: EmptyView()
        case .loading: Text("Looking for lyrics…")
        case .instrumental: Text("Instrumental")
        case .notFound: Text("No lyrics found")
        case .failed:
            Text("Couldn't reach the lyrics database")
            Button("Try Again") { model.retryLyrics() }
        }
    }
}
