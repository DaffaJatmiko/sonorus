import Foundation
import NaturalLanguage

extension Lyrics {
    /// The language most of the song's lines are in, such as "en" or "ko", or nil when it isn't clear.
    public var language: Locale.Language? {
        let counts = Dictionary(grouping: lineLanguages.values, by: \.minimalIdentifier)
        return counts.max { ($0.value.count, $1.key) < ($1.value.count, $0.key) }?.value.first
    }

    /// The language of each line, keyed by its text. Lines with no clear language are left out.
    ///
    /// Songs often mix languages: K-pop puts English between Korean lines, and inside them. Lines with
    /// letters from a script other than Latin, such as Korean or Japanese, take the language of those
    /// letters. Lines in Latin letters alone are too short to tell apart one by one ("Oh yeah" could be
    /// Dutch, "Ah ya ya" Indonesian), so they all take the language most of them are in, each line
    /// counting as much as it has letters. Read as one text instead, a few "ya ya" lines made a song's
    /// fourteen English lines look Indonesian.
    public var lineLanguages: [String: Locale.Language] {
        let texts = Set(lines.map(\.text)).filter { $0.unicodeScalars.contains(where: Self.isLetter) }
        var result: [String: Locale.Language] = [:]
        var latinOnly: [String] = []
        var votes: [String: (language: Locale.Language, letters: Int)] = [:]
        for text in texts {
            let other = String(String.UnicodeScalarView(text.unicodeScalars.filter { !Self.isLatin($0) }))
            if other.unicodeScalars.contains(where: Self.isLetter) {
                result[text] = Self.recognise(other)
            } else {
                latinOnly.append(text)
                if let language = Self.recognise(text, sure: 0) {
                    votes[language.minimalIdentifier, default: (language, 0)].letters +=
                        text.unicodeScalars.filter(Self.isLetter).count
                }
            }
        }
        let winner = votes.values.max {
            ($0.letters, $1.language.minimalIdentifier) < ($1.letters, $0.language.minimalIdentifier)
        }
        if let latin = winner?.language {
            for text in latinOnly { result[text] = latin }
        }
        return result
    }

    /// The language of `text`, if the recognizer is more than `sure` certain of it.
    private static func recognise(_ text: String, sure: Double = 0.5) -> Locale.Language? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let best = recognizer.languageHypotheses(withMaximum: 1).first, best.value > sure else { return nil }
        return Locale.Language(identifier: best.key.rawValue)
    }

    private static func isLetter(_ scalar: Unicode.Scalar) -> Bool {
        scalar.properties.isAlphabetic
    }

    /// Letters used by English, Indonesian, Spanish, Vietnamese and the like.
    private static func isLatin(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x41...0x5A, 0x61...0x7A, 0xC0...0x24F, 0x1E00...0x1EFF: true
        default: false
        }
    }
}
