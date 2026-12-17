import SwiftUI

struct FloatingLyricView: View {
    let model: AppModel
    var style = LyricStyle.standard
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var text: String? {
        if model.isMovingFloatingLine { return model.visibleText ?? "Drag me anywhere" }
        return model.showsFloatingLine ? model.visibleText : nil
    }

    var body: some View {
        ZStack {
            if let text {
                line(text)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(style.lineChange, value: text)
        .environment(\.colorScheme, .dark)
    }

    private func line(_ text: String) -> some View {
        ZStack {
            Text(text)
                .font(style.font)
                .foregroundStyle(style.textColor)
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
        .padding(style.padding)
        .glassEffect(.regular.tint(style.tint), in: .rect(cornerRadius: style.cornerRadius))
        .overlay {
            if model.isMovingFloatingLine {
                RoundedRectangle(cornerRadius: style.cornerRadius)
                    .strokeBorder(.white.opacity(0.9), style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
            }
        }
    }
}
