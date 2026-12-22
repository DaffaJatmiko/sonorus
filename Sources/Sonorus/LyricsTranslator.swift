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

    /// Translates each line from its own language, because songs mix them: a K-pop song read as English
    /// had its English translated and its Korean left as it was.
    func translate(_ lyrics: Lyrics) async -> LyricsTranslation {
        guard let songLanguage = lyrics.language else { return .notNeeded }
        let languages = lyrics.lineLanguages
        var groups: [String: (language: Locale.Language, lines: [String])] = [:]
        for text in Set(lyrics.lines.map(\.text)) where !text.isEmpty {
            let language = languages[text] ?? songLanguage
            guard !Self.isUnderstood(language) else { continue }
            groups[language.minimalIdentifier, default: (language, [])].lines.append(text)
        }
        // Of the lines that need translating, the language most are in decides whether there is
        // anything worth showing. A song that is partly Indonesian still has its other lines translated.
        guard let main = groups.values.max(by: { $0.lines.count < $1.lines.count })?.language else { return .notNeeded }
        switch await LanguageAvailability().status(from: main, to: Self.target) {
        case .installed: break
        case .supported: return .needsDownload(main)
        default: return .unavailable
        }

        var pairs: [String: String] = [:]
        var didTranslate = false
        for (language, lines) in groups.values {
            // A few lines in a language that isn't downloaded stay as they are, rather than holding up the rest.
            guard await LanguageAvailability().status(from: language, to: Self.target) == .installed else { continue }
            let session = TranslationSession(installedSource: language, target: Self.target)
            guard let answers = try? await session.translations(from: lines.map { .init(sourceText: $0) }) else { continue }
            didTranslate = true
            for answer in answers where answer.targetText.caseInsensitiveCompare(answer.sourceText) != .orderedSame {
                pairs[answer.sourceText] = answer.targetText
            }
        }
        return didTranslate ? .translated(pairs) : .unavailable
    }

    private static func isUnderstood(_ language: Locale.Language) -> Bool {
        language.languageCode.map { understood.contains($0.identifier) } ?? false
    }
}

extension Locale.Language {
    /// "Korean" for `ko`.
    var name: String {
        Locale(identifier: "en").localizedString(forIdentifier: minimalIdentifier) ?? minimalIdentifier
    }
}
