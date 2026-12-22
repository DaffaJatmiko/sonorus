import Foundation
import NaturalLanguage

extension Lyrics {
    /// The language most of the song is in, such as "en" or "ko", or nil when it isn't clear.
    public var language: Locale.Language? {
        let recognizer = NLLanguageRecognizer()
        // Choruses repeat, and counting them every time would drown out the rest.
        recognizer.processString(Set(lines.map(\.text)).sorted().joined(separator: "\n"))
        guard let best = recognizer.languageHypotheses(withMaximum: 1).first, best.value > 0.5 else { return nil }
        return Locale.Language(identifier: best.key.rawValue)
    }
}
