import AppKit
import SwiftUI

struct SettingsView: View {
    @Bindable var settings: AppSettings
    private let families = NSFontManager.shared.availableFontFamilies

    var body: some View {
        Form {
            Section {
                LyricPill(text: "This is how lyrics look", style: settings.style)
                    .frame(maxWidth: .infinity, minHeight: 120)
                    .background(preview)
                    .listRowInsets(EdgeInsets())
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
            }
            Section("Background") {
                ColorPicker("Colour", selection: color(\.backgroundColor), supportsOpacity: false)
                Slider(value: $settings.style.backgroundOpacity, in: 0...1) {
                    Text("Opacity: \(Int((settings.style.backgroundOpacity * 100).rounded()))%")
                }
            }
            Section("Show lyrics") {
                Toggle("Floating above windows", isOn: $settings.showsFloatingLine)
                Toggle("In the menu bar", isOn: $settings.showsMenuBarLine)
            }
            Section {
                Button("Reset Look") { settings.style = LyricStyle() }
                    .disabled(settings.style == LyricStyle())
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 710)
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
    private let settings: AppSettings
    private var window: NSWindow?

    init(settings: AppSettings) { self.settings = settings }

    func show() {
        let window = window ?? {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(settings: settings)))
            window.title = "Sonorus Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            return window
        }()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }
}
