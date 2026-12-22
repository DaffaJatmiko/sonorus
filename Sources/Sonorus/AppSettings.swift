import Foundation
import Observation

/// What the person has chosen, saved between launches.
@MainActor @Observable
final class AppSettings {
    var showsFloatingLine: Bool { didSet { defaults.set(showsFloatingLine, forKey: "showsFloatingLine") } }
    var showsMenuBarLine: Bool { didSet { defaults.set(showsMenuBarLine, forKey: "showsMenuBarLine") } }
    var showsNotchLine: Bool { didSet { defaults.set(showsNotchLine, forKey: "showsNotchLine") } }
    var showsTranslation: Bool { didSet { defaults.set(showsTranslation, forKey: "showsTranslation") } }
    var showsNowPlaying: Bool { didSet { defaults.set(showsNowPlaying, forKey: "showsNowPlaying") } }
    /// On by default, because a full menu bar can hide Sonorus's menu bar icon.
    var showsInDock: Bool { didSet { defaults.set(showsInDock, forKey: "showsInDock") } }
    var card: CardOptions { didSet { defaults.set(try? JSONEncoder().encode(card), forKey: "nowPlayingCard") } }
    var style: LyricStyle { didSet { defaults.set(try? JSONEncoder().encode(style), forKey: "lyricStyle") } }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        func flag(_ key: String) -> Bool { defaults.object(forKey: key) as? Bool ?? true }
        showsFloatingLine = flag("showsFloatingLine")
        showsMenuBarLine = flag("showsMenuBarLine")
        showsNotchLine = flag("showsNotchLine")
        showsTranslation = flag("showsTranslation")
        showsInDock = flag("showsInDock")
        showsNowPlaying = flag("showsNowPlaying")
        card = defaults.data(forKey: "nowPlayingCard")
            .flatMap { try? JSONDecoder().decode(CardOptions.self, from: $0) } ?? CardOptions()
        style = defaults.data(forKey: "lyricStyle")
            .flatMap { try? JSONDecoder().decode(LyricStyle.self, from: $0) } ?? LyricStyle()
    }
}
