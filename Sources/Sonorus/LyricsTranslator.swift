import Foundation
import SonorusCore
import Translation

enum LyricsTranslation: Equatable, Sendable {
    /// Each line of the song with its translation.
    case translated([String: String])
    /// The song is already in the person's language, or it has no clear language.
    case notNeeded
    /// macOS can translate this language once it has been downloaded.
    case needsDownload(Locale.Language)
    case unavailable
}

protocol LyricsTranslator: Sendable {
    func translate(_ lyrics: Lyrics) async -> LyricsTranslation
    /// Whether songs in this language can be translated without downloading anything.
    func isReady(_ language: Locale.Language) async -> Bool
}

/// Uses the translator built into macOS. Lyrics never leave the Mac.
struct AppleTranslator: LyricsTranslator {
    static let target = Locale.Language(identifier: "id")
    /// Malay is so close to Indonesian that the two get mistaken for each other.
    private static let understood: Set<String> = ["id", "ms"]

    func isReady(_ language: Locale.Language) async -> Bool {
        await LanguageAvailability().status(from: language, to: Self.target) == .installed
    }

    func translate(_ lyrics: Lyrics) async -> LyricsTranslation {
        guard let language = lyrics.language, let code = language.languageCode?.identifier,
              !Self.understood.contains(code)
        else { return .notNeeded }

        switch await LanguageAvailability().status(from: language, to: Self.target) {
        case .installed: break
        case .supported: return .needsDownload(language)
        default: return .unavailable
        }

        let lines = Set(lyrics.lines.map(\.text)).filter { !$0.isEmpty }
        let session = TranslationSession(installedSource: language, target: Self.target)
        guard let answers = try? await session.translations(from: lines.map { .init(sourceText: $0) }) else {
            return .unavailable
        }
        let pairs = answers
            .filter { $0.targetText.caseInsensitiveCompare($0.sourceText) != .orderedSame }
            .map { ($0.sourceText, $0.targetText) }
        return .translated(Dictionary(pairs) { first, _ in first })
    }
}

extension Locale.Language {
    /// "Korean" for `ko`.
    var name: String {
        Locale(identifier: "en").localizedString(forIdentifier: minimalIdentifier) ?? minimalIdentifier
    }
}
