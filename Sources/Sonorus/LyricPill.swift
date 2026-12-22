import SwiftUI

/// A lyric with its translation below it.
struct LyricText: View {
    let text: String
    var translation: String?
    let style: LyricStyle
    /// Instead of the size in `style`, for places with less room.
    var fontSize: Double?

    var body: some View {
        let size = fontSize ?? style.fontSize
        VStack(spacing: size * 0.08) {
            Text(text)
                .font(style.font(size: size))
                .lineLimit(2)
            if let translation {
                Text(translation)
                    .font(style.font(size: max(size * 0.62, 11)))
                    .opacity(0.8)
                    .lineLimit(2)
                    .transition(.opacity)
            }
        }
        .foregroundStyle(style.textColor.color.opacity(style.textOpacity))
        .modifier(TextEffectModifier(style: style, size: size))
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.6)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct TextEffectModifier: ViewModifier {
    let style: LyricStyle
    let size: Double

    func body(content: Content) -> some View {
        switch style.textEffect {
        case .none: content
        case .shadow: content.shadow(color: .black.opacity(0.75), radius: 3, y: 1)
        case .glow: content.shadow(color: style.textColor.color.opacity(0.85), radius: size * 0.3)
        }
    }
}

/// One lyric on a piece of glass.
struct LyricPill: View {
    let text: String
    var translation: String?
    let style: LyricStyle
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            LyricText(text: text, translation: translation, style: style)
                .id(text)
                .transition(reduceMotion ? .opacity : .asymmetric(
                    insertion: .opacity.combined(with: .offset(y: 10)),
                    removal: .opacity.combined(with: .offset(y: -10))
                ))
        }
        .padding(LyricStyle.padding)
        .background(
            // Painted on clear glass. The regular kind has a shade of its own that can't be turned off.
            style.backgroundColor.color.opacity(style.backgroundOpacity),
            in: .rect(cornerRadius: LyricStyle.cornerRadius)
        )
        .glassEffect(.clear, in: .rect(cornerRadius: LyricStyle.cornerRadius))
        .environment(\.colorScheme, .dark)
    }
}
