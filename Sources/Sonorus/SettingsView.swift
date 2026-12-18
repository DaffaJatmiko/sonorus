import AppKit
import ServiceManagement
import SwiftUI
import Translation
import _Translation_SwiftUI // Normally implied, but Scripts/test.sh has to turn that off.

struct SettingsView: View {
    let model: AppModel
    @Bindable var settings: AppSettings
    @State private var download: TranslationSession.Configuration?
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginProblem: String?
    private let families = NSFontManager.shared.availableFontFamilies

    var body: some View {
        Form {
            Section {
                LyricPill(
                    text: "This is how lyrics look",
                    translation: settings.showsTranslation ? "Beginilah tampilan liriknya" : nil,
                    style: settings.style
                )
                    .frame(maxWidth: .infinity, minHeight: 140)
                    .background(preview)
                    .listRowInsets(EdgeInsets())
            }
            Section("Style") {
                StylePicker(style: $settings.style)
                    .frame(maxWidth: .infinity)
            }
            Section("Translation") {
                Toggle("Indonesian below each line", isOn: $settings.showsTranslation)
                if settings.showsTranslation { translationStatus }
            }
            Section("Text") {
                Picker("Font", selection: $settings.style.fontFamily) {
                    Text("System").tag(String?.none)
                    Divider()
                    ForEach(families, id: \.self) { Text($0).tag(String?.some($0)) }
                }
                Slider(value: $settings.style.fontSize, in: LyricStyle.fontSizes, step: 1) {
                    Text("Size: \(Int(settings.style.fontSize))")
                }
                ColorPicker("Colour", selection: color(\.textColor), supportsOpacity: false)
                Slider(value: $settings.style.textOpacity, in: LyricStyle.textOpacities) {
                    Text("Opacity: \(Int((settings.style.textOpacity * 100).rounded()))%")
                }
            }
            Section("Background") {
                ColorPicker("Colour", selection: color(\.backgroundColor), supportsOpacity: false)
                Slider(value: $settings.style.backgroundOpacity, in: 0...1) {
                    Text("Opacity: \(Int((settings.style.backgroundOpacity * 100).rounded()))%")
                }
            }
            Section("Show lyrics") {
                Toggle("Floating above windows", isOn: $settings.showsFloatingLine)
                LabeledContent("Position") {
                    Button(model.isMovingFloatingLine ? "Done Moving" : "Move Lyrics") {
                        model.isMovingFloatingLine.toggle()
                    }
                    .disabled(!settings.showsFloatingLine && !model.isMovingFloatingLine)
                }
                Toggle("In the menu bar", isOn: $settings.showsMenuBarLine)
                Toggle("Below the notch", isOn: $settings.showsNotchLine)
            }
            Section {
                Button("Reset Look") { settings.style = LyricStyle() }
                    .disabled(settings.style == LyricStyle())
            }
            Section("App") {
                Toggle(isOn: $settings.showsInDock) {
                    Text("Show in the Dock")
                    Text("Click the Dock icon to come back here, even when the menu bar is full.")
                }
                .onChange(of: settings.showsInDock) { _, shows in showInDock(shows) }
                Toggle("Open at login", isOn: openAtLogin)
                if let loginProblem {
                    Text(loginProblem).foregroundStyle(.red)
                }
                LabeledContent {
                    Button("Quit Sonorus") { NSApp.terminate(nil) }
                } label: {
                    Text("Can't see Sonorus?")
                    Text("Open it again from Spotlight or Applications to come back here.")
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 1000)
        .translationTask(download) { session in
            // SwiftUI hands over the session and only this closure uses it.
            nonisolated(unsafe) let session = session
            guard let language = download?.source else { return }
            // Shows macOS's own window for downloading a language. It can report an error even when the
            // download went ahead, so Sonorus waits for the language either way.
            try? await session.prepareTranslation()
            model.waitForDownload(of: language)
        }
    }

    @ViewBuilder private var translationStatus: some View {
        if case .needsDownload(let language) = model.translation, model.downloadingLanguage == language {
            LabeledContent {
                ProgressView().controlSize(.small)
            } label: {
                Text("Downloading \(language.name)…")
                Text("This takes a few minutes. The lyrics will be translated when it's done.")
            }
        } else if case .needsDownload(let language) = model.translation {
            LabeledContent("This song is in \(language.name), which your Mac has to download first") {
                Button("Download…") {
                    if download?.source == language {
                        download?.invalidate()
                    } else {
                        download = TranslationSession.Configuration(source: language, target: AppleTranslator.target)
                    }
                }
            }
        } else if model.translation == .unavailable {
            Text("Your Mac can't translate this song").foregroundStyle(.secondary)
        }
    }

    private var openAtLogin: Binding<Bool> {
        Binding(
            get: { opensAtLogin },
            set: { opens in
                do {
                    if opens { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    loginProblem = nil
                } catch {
                    loginProblem = "Couldn't change this: \(error.localizedDescription)"
                }
                opensAtLogin = SMAppService.mainApp.status == .enabled
            }
        )
    }

    private func showInDock(_ shows: Bool) {
        NSApp.setActivationPolicy(shows ? .regular : .accessory)
        // Leaving the Dock hides the app's windows, so bring this one back.
        DispatchQueue.main.async { NSApp.activate() }
    }

    /// Half light and half dark, because lyrics have to be readable on both.
    private var preview: some View {
        HStack(spacing: 0) {
            Color.white
            Color(white: 0.13)
        }
    }

    private func color(_ part: WritableKeyPath<LyricStyle, LyricStyle.RGB>) -> Binding<Color> {
        Binding(
            get: { settings.style[keyPath: part].color },
            set: { settings.style[keyPath: part] = LyricStyle.RGB($0) }
        )
    }
}

/// SwiftUI's own settings window opens behind other apps when the app has no Dock icon.
@MainActor
final class SettingsWindow {
    private let model: AppModel
    private let settings: AppSettings
    private var window: NSWindow?

    init(model: AppModel, settings: AppSettings) {
        self.model = model
        self.settings = settings
    }

    func show() {
        let window = window ?? {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model, settings: settings)))
            window.title = "Sonorus Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            return window
        }()
        self.window = window
        // The language may have been downloaded in System Settings meanwhile.
        if case .needsDownload = model.translation, model.downloadingLanguage == nil { model.updateTranslation() }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }
}
