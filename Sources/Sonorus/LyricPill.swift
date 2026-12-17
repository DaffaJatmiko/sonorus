import SwiftUI

/// One lyric on a piece of glass.
struct LyricPill: View {
    let text: String
    let style: LyricStyle
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Text(text)
                .font(style.font())
                .foregroundStyle(style.textColor.color)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .fixedSize(horizontal: false, vertical: true)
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
