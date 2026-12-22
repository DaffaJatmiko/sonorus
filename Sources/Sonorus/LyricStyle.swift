import SwiftUI

/// Everything about how lyrics look and move. Every place that shows lyrics follows it.
/// The first group can be changed in Settings. The values here are what a new install starts with.
struct LyricStyle: Equatable {
    /// A font family such as "Avenir Next", or nil for the system font.
    var fontFamily: String?
    var fontSize: Double = 26
    var textColor = RGB(red: 1, green: 1, blue: 1)
    var textOpacity = 1.0
    var backgroundColor = RGB(red: 0, green: 0, blue: 0)
    /// 0 is clear glass, 1 is a solid background.
    var backgroundOpacity = 0.45
    /// Only set by the ready-made styles.
    var textEffect = TextEffect.none

    enum TextEffect: String, Codable {
        case none
        /// A dark shadow, so text without a background stays readable.
        case shadow
        /// The text colour shining around the text.
        case glow
    }

    static let fontSizes = 14.0...48.0
    /// Fainter text than this is too hard to read.
    static let textOpacities = 0.3...1.0
    static let padding = EdgeInsets(top: 12, leading: 28, bottom: 13, trailing: 28)
    static let cornerRadius: CGFloat = 28
    static let lineChange = Animation.smooth(duration: 0.35)

    func font(size: Double? = nil, weight: Font.Weight = .semibold) -> Font {
        let size = size ?? fontSize
        return fontFamily.map { Font.custom($0, fixedSize: size).weight(weight) }
            ?? .system(size: size, weight: weight, design: .rounded)
    }

    struct RGB: Codable, Equatable {
        var red: Double
        var green: Double
        var blue: Double

        var color: Color { Color(.sRGB, red: red, green: green, blue: blue) }

        init(red: Double, green: Double, blue: Double) {
            self.red = red
            self.green = green
            self.blue = blue
        }

        init(_ color: Color) {
            let resolved = NSColor(color).usingColorSpace(.sRGB) ?? .white
            self.init(red: resolved.redComponent, green: resolved.greenComponent, blue: resolved.blueComponent)
        }
    }
}

// Saved with a default for everything missing, so adding a setting later doesn't reset the others.
extension LyricStyle: Codable {
    private enum CodingKeys: CodingKey {
        case fontFamily, fontSize, textColor, textOpacity, backgroundColor, backgroundOpacity, textEffect
    }

    init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        fontFamily = try saved.decodeIfPresent(String.self, forKey: .fontFamily)
        fontSize = try saved.decodeIfPresent(Double.self, forKey: .fontSize) ?? fontSize
        textColor = try saved.decodeIfPresent(RGB.self, forKey: .textColor) ?? textColor
        textOpacity = try saved.decodeIfPresent(Double.self, forKey: .textOpacity) ?? textOpacity
        textEffect = (try? saved.decodeIfPresent(TextEffect.self, forKey: .textEffect)) ?? textEffect
        backgroundColor = try saved.decodeIfPresent(RGB.self, forKey: .backgroundColor) ?? backgroundColor
        backgroundOpacity = try saved.decodeIfPresent(Double.self, forKey: .backgroundOpacity) ?? backgroundOpacity
    }
}

/// A ready-made look. Choosing one changes the colours and keeps the font.
struct StylePreset: Identifiable {
    let name: String
    let textColor: LyricStyle.RGB
    let backgroundColor: LyricStyle.RGB
    let backgroundOpacity: Double
    var textEffect = LyricStyle.TextEffect.none

    var id: String { name }

    static let all = [
        StylePreset(name: "Glass", textColor: .init(red: 1, green: 1, blue: 1),
                    backgroundColor: .init(red: 0, green: 0, blue: 0), backgroundOpacity: 0.45),
        StylePreset(name: "Midnight", textColor: .init(red: 1, green: 1, blue: 1),
                    backgroundColor: .init(red: 0.04, green: 0.04, blue: 0.07), backgroundOpacity: 0.92),
        StylePreset(name: "Paper", textColor: .init(red: 0.13, green: 0.12, blue: 0.11),
                    backgroundColor: .init(red: 0.98, green: 0.96, blue: 0.92), backgroundOpacity: 0.92),
        StylePreset(name: "Clear", textColor: .init(red: 1, green: 1, blue: 1),
                    backgroundColor: .init(red: 0, green: 0, blue: 0), backgroundOpacity: 0, textEffect: .shadow),
        StylePreset(name: "Neon", textColor: .init(red: 0.22, green: 1, blue: 0.08),
                    backgroundColor: .init(red: 0, green: 0, blue: 0), backgroundOpacity: 0.75, textEffect: .glow),
    ]

    func applied(to style: LyricStyle) -> LyricStyle {
        var style = style
        style.textColor = textColor
        style.textOpacity = 1
        style.backgroundColor = backgroundColor
        style.backgroundOpacity = backgroundOpacity
        style.textEffect = textEffect
        return style
    }

    func matches(_ style: LyricStyle) -> Bool { applied(to: style) == style }
}
