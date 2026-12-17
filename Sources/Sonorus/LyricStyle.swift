import SwiftUI

/// Everything about how lyrics look and move. Every place that shows lyrics follows it.
/// The first group can be changed in Settings. The values here are what a new install starts with.
struct LyricStyle: Equatable {
    /// A font family such as "Avenir Next", or nil for the system font.
    var fontFamily: String?
    var fontSize: Double = 26
    var textColor = RGB(red: 1, green: 1, blue: 1)
    var backgroundColor = RGB(red: 0, green: 0, blue: 0)
    /// 0 is clear glass, 1 is a solid background.
    var backgroundOpacity = 0.45

    static let fontSizes = 14.0...48.0
    static let padding = EdgeInsets(top: 12, leading: 28, bottom: 13, trailing: 28)
    static let cornerRadius: CGFloat = 28
    static let lineChange = Animation.smooth(duration: 0.35)

    func font(size: Double? = nil) -> Font {
        let size = size ?? fontSize
        return fontFamily.map { Font.custom($0, fixedSize: size).weight(.semibold) }
            ?? .system(size: size, weight: .semibold, design: .rounded)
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
    private enum CodingKeys: CodingKey { case fontFamily, fontSize, textColor, backgroundColor, backgroundOpacity }

    init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        fontFamily = try saved.decodeIfPresent(String.self, forKey: .fontFamily)
        fontSize = try saved.decodeIfPresent(Double.self, forKey: .fontSize) ?? fontSize
        textColor = try saved.decodeIfPresent(RGB.self, forKey: .textColor) ?? textColor
        backgroundColor = try saved.decodeIfPresent(RGB.self, forKey: .backgroundColor) ?? backgroundColor
        backgroundOpacity = try saved.decodeIfPresent(Double.self, forKey: .backgroundOpacity) ?? backgroundOpacity
    }
}
