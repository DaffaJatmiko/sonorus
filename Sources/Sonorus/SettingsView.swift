import AppKit
import ServiceManagement
import SonorusCore
import SwiftUI
import Translation
import _Translation_SwiftUI // Normally implied, but Scripts/test.sh has to turn that off.

enum SettingsPage: String, CaseIterable, Identifiable {
    case lyrics, nowPlaying, translation, general

    var id: Self { self }

    var title: String {
        switch self {
        case .lyrics: "Lyrics"
        case .nowPlaying: "Now Playing"
        case .translation: "Translation"
        case .general: "General"
        }
    }

    var symbol: String {
        switch self {
        case .lyrics: "music.note"
        case .nowPlaying: "rectangle.inset.topright.filled"
        case .translation: "character.bubble"
        case .general: "gearshape"
        }
    }

    var tint: Color {
        switch self {
        case .lyrics: .purple
        case .nowPlaying: .orange
        case .translation: .green
        case .general: .gray
        }
    }
}

/// Which settings page is showing, so the menu can open a particular one.
@MainActor @Observable
final class SettingsNavigation {
    var page: SettingsPage? = .lyrics
}

struct SettingsView: View {
    let model: AppModel
    @Bindable var settings: AppSettings
    @Bindable var navigation: SettingsNavigation
    /// Kept here rather than on the Translation page, so a download carries on if the page changes.
    @State private var download: TranslationSession.Configuration?

    var body: some View {
        NavigationSplitView {
            List(SettingsPage.allCases, selection: $navigation.page) { page in
                Label {
                    Text(page.title)
                } icon: {
                    Image(systemName: page.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(page.tint.gradient, in: .rect(cornerRadius: 5))
                }
                .padding(.vertical, 2)
            }
            .navigationSplitViewColumnWidth(180)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            Group {
                switch navigation.page ?? .lyrics {
                case .lyrics: LyricsPage(model: model, settings: settings)
                case .nowPlaying: NowPlayingPage(model: model, settings: settings)
                case .translation: TranslationPage(model: model, settings: settings, download: startDownload)
                case .general: GeneralPage(settings: settings)
                }
            }
            .formStyle(.grouped)
            .navigationTitle((navigation.page ?? .lyrics).title)
            .environment(navigation)
        }
        .frame(width: 720, height: 640)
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

    private func startDownload(_ language: Locale.Language) {
        if download?.source == language {
            download?.invalidate()
        } else {
            download = TranslationSession.Configuration(source: language, target: AppleTranslator.target)
        }
    }
}

// MARK: - Lyrics

private struct LyricsPage: View {
    let model: AppModel
    @Bindable var settings: AppSettings
    private let families = NSFontManager.shared.availableFontFamilies

    var body: some View {
        Form {
            Section {
                LyricPreview(style: settings.style, showsTranslation: settings.showsTranslation)
                    .listRowInsets(EdgeInsets())
            }
            Section("Style") {
                StylePicker(style: $settings.style)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            Section("Text") {
                Picker("Font", selection: $settings.style.fontFamily) {
                    Text("System").tag(String?.none)
                    Divider()
                    ForEach(families, id: \.self) { Text($0).tag(String?.some($0)) }
                }
                SliderRow(title: "Size", value: $settings.style.fontSize, range: LyricStyle.fontSizes, step: 1) {
                    "\(Int($0)) pt"
                }
                ColorPicker("Colour", selection: color(\.textColor), supportsOpacity: false)
                SliderRow(title: "Opacity", value: $settings.style.textOpacity, range: LyricStyle.textOpacities, format: percent)
            }
            Section("Background") {
                ColorPicker("Colour", selection: color(\.backgroundColor), supportsOpacity: false)
                SliderRow(title: "Opacity", value: $settings.style.backgroundOpacity, range: 0...1, format: percent)
            }
            Section("Show lyrics") {
                Toggle("Floating above windows", isOn: $settings.showsFloatingLine)
                Toggle("In the menu bar", isOn: $settings.showsMenuBarLine)
                Toggle("Below the notch", isOn: $settings.showsNotchLine)
                Toggle("In the now-playing card", isOn: $settings.card.showsLyrics)
                LabeledContent("Position on screen") {
                    Button(model.isMovingFloatingLine ? "Done Moving" : "Move Lyrics") {
                        model.isMovingFloatingLine.toggle()
                    }
                    .disabled(!settings.showsFloatingLine && !model.isMovingFloatingLine)
                }
            }
            Section {
                HStack {
                    Spacer()
                    Button("Reset Look") {
                        withAnimation(LyricStyle.lineChange) { settings.style = LyricStyle() }
                    }
                    .disabled(settings.style == LyricStyle())
                }
            }
        }
    }

    private func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))%" }

    private func color(_ part: WritableKeyPath<LyricStyle, LyricStyle.RGB>) -> Binding<Color> {
        Binding(
            get: { settings.style[keyPath: part].color },
            set: { settings.style[keyPath: part] = LyricStyle.RGB($0) }
        )
    }
}

/// The lyric as it will look, over a light and a dark background, because it has to be readable on both.
private struct LyricPreview: View {
    let style: LyricStyle
    let showsTranslation: Bool

    var body: some View {
        LyricPill(
            text: "This is how lyrics look",
            translation: showsTranslation ? "Beginilah tampilan liriknya" : nil,
            style: style
        )
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, minHeight: 150)
        .background {
            HStack(spacing: 0) {
                LinearGradient(colors: [Color(red: 0.96, green: 0.94, blue: 0.9), Color(red: 0.87, green: 0.9, blue: 0.94)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                LinearGradient(colors: [Color(red: 0.17, green: 0.35, blue: 0.46), Color(red: 0.31, green: 0.26, blue: 0.46)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
        .animation(LyricStyle.lineChange, value: style)
    }
}

/// A slider with its value written beside it.
private struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double?
    let format: (Double) -> String

    init(title: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double? = nil,
         format: @escaping (Double) -> String) {
        self.title = title
        _value = value
        self.range = range
        self.step = step
        self.format = format
    }

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 10) {
                // Rounded here rather than with the slider's own step, which draws a tick mark for every value.
                Slider(value: Binding(
                    get: { value },
                    set: { new in value = step.map { (new / $0).rounded() * $0 } ?? new }
                ), in: range)
                Text(format(value))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 44, alignment: .trailing)
            }
            .frame(width: 260)
            .labelsHidden()
        }
    }
}

// MARK: - Now Playing

private struct NowPlayingPage: View {
    let model: AppModel
    @Bindable var settings: AppSettings
    @Environment(SettingsNavigation.self) private var navigation

    // A made-up song, so the preview never pairs a real artist with lyrics they didn't write.
    private static let example = Track(id: "example", title: "Night Bus", artist: "Sonorus", album: "Demo", duration: 204)
    private static let exampleLines = CardLyrics.Content.lines(
        ["City lights are humming low", "I left the window open for you", "Stay", "Anywhere at all"]
            .enumerated().map { LyricLine(start: Double($0.offset) * 4, text: $0.element) },
        current: 1,
        translations: ["City lights are humming low": "Lampu kota berdengung pelan",
                       "I left the window open for you": "Kubiarkan jendela terbuka untukmu",
                       "Stay": "Tinggallah", "Anywhere at all": "Ke mana saja"]
    )

    /// The preview is smaller than the real card can be, so the page stays readable.
    private var previewOptions: CardOptions {
        var options = settings.card
        options.width = min(options.width, 340)
        options.height = 340
        return options
    }

    var body: some View {
        Form {
            Section {
                NowPlayingCard(
                    track: model.playback?.track ?? Self.example,
                    playback: model.playback ?? Playback(track: Self.example, isPlaying: true, position: 86, measuredAt: .now),
                    artwork: model.artwork,
                    style: settings.style,
                    options: previewOptions,
                    lyrics: Self.exampleLines
                )
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity)
                .background {
                    LinearGradient(colors: [Color(red: 0.17, green: 0.35, blue: 0.46), Color(red: 0.78, green: 0.42, blue: 0.52)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
                .listRowInsets(EdgeInsets())
                .animation(LyricStyle.lineChange, value: settings.card)
            }
            Section {
                Toggle(isOn: $settings.showsNowPlaying) {
                    Text("Show the now-playing card")
                    Text("Floats in a corner while a song is playing or paused.")
                }
            }
            Section("Show on the card") {
                Toggle("Lyrics", isOn: $settings.card.showsLyrics)
                Toggle("Cover", isOn: $settings.card.showsCover)
                Toggle("Song name", isOn: $settings.card.showsTitle)
                Toggle("Artist", isOn: $settings.card.showsArtist)
                Toggle("Album", isOn: $settings.card.showsAlbum)
                Toggle("Progress", isOn: $settings.card.showsProgress)
                Toggle(isOn: $settings.card.showsButtons) {
                    Text("Previous, play and next buttons")
                    Text("Control Spotify or Music from the card.")
                }
            }
            .disabled(!settings.showsNowPlaying)
            Section("Size and position") {
                Text("Drag the card to move it, and drag its edges or corners to resize it, like any window. Lyrics grow with the width. Shorter cards make room for the lyrics: below about 290 points the top row shrinks and the buttons move up into it, and below 170 only the lyrics show.")
                    .foregroundStyle(.secondary)
                LabeledContent {
                    Button("Reset Size") {
                        settings.card.width = CardOptions().width
                        settings.card.height = CardOptions().height
                    }
                    .disabled(settings.card.width == CardOptions().width && settings.card.height == CardOptions().height)
                } label: {
                    Text("Size")
                    Text("\(Int(settings.card.width)) × \(settings.card.showsLyrics ? "\(Int(settings.card.height))" : "fits content") points")
                }
            }
            Section {
                LabeledContent {
                    Button("Edit Look…") { navigation.page = .lyrics }
                } label: {
                    Text("Colours")
                    Text("The card uses the same style and colours as the lyrics.")
                }
            }
        }
    }
}

// MARK: - Translation

private struct TranslationPage: View {
    let model: AppModel
    @Bindable var settings: AppSettings
    let download: (Locale.Language) -> Void

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $settings.showsTranslation) {
                    Text("Indonesian below each line")
                    Text("Translated on your Mac. Lyrics never leave it. Indonesian songs aren't translated.")
                }
                if settings.showsTranslation { status }
            }
            Section {
                LabeledContent {
                    Button("Open Translation Languages…") {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Localization-Settings.extension")!)
                    }
                } label: {
                    Text("Downloaded languages")
                    Text("See or remove them in System Settings, under Language & Region.")
                }
            }
        }
    }

    @ViewBuilder private var status: some View {
        if case .needsDownload(let language) = model.translation, model.downloadingLanguage == language {
            LabeledContent {
                ProgressView().controlSize(.small)
            } label: {
                Text("Downloading \(language.name)…")
                Text("This takes a few minutes. The lyrics will be translated when it's done.")
            }
        } else if case .needsDownload(let language) = model.translation {
            LabeledContent {
                Button("Download…") { download(language) }
            } label: {
                Text("This song is in \(language.name)")
                Text("Your Mac has to download \(language.name) once to translate it.")
            }
        } else if model.translation == .unavailable {
            Text("Your Mac can't translate this song").foregroundStyle(.secondary)
        } else if case .translated = model.translation {
            Label("Translating this song", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
    }
}

// MARK: - General

private struct GeneralPage: View {
    @Bindable var settings: AppSettings
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginProblem: String?

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $settings.showsInDock) {
                    Text("Show in the Dock")
                    Text("Click the Dock icon to come back here, even when the menu bar is full.")
                }
                .onChange(of: settings.showsInDock) { _, shows in showInDock(shows) }
                Toggle("Open at login", isOn: openAtLogin)
                if let loginProblem {
                    Text(loginProblem).foregroundStyle(.red)
                }
            }
            Section {
                LabeledContent {
                    Button("Quit Sonorus") { NSApp.terminate(nil) }
                } label: {
                    Text("Can't see Sonorus?")
                    Text("Open it again from Spotlight or Applications to come back here.")
                }
            }
            Section {
                LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–")
                LabeledContent("Lyrics from", value: "LRCLIB")
            }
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
}

// MARK: - Window

/// SwiftUI's own settings window opens behind other apps when the app has no Dock icon.
@MainActor
final class SettingsWindow {
    private let model: AppModel
    private let settings: AppSettings
    private let navigation = SettingsNavigation()
    private var window: NSWindow?

    init(model: AppModel, settings: AppSettings) {
        self.model = model
        self.settings = settings
    }

    func show() { show(page: nil) }

    func show(page: SettingsPage?) {
        if let page { navigation.page = page }
        let window = window ?? {
            let view = SettingsView(model: model, settings: settings, navigation: navigation)
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = "Sonorus Settings"
            window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
            window.toolbarStyle = .unified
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
