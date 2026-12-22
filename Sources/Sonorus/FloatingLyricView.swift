import SwiftUI

struct FloatingLyricView: View {
    let model: AppModel
    let settings: AppSettings

    private var text: String? {
        if model.isMovingFloatingLine { return model.visibleText ?? "Drag me anywhere" }
        return settings.showsFloatingLine ? model.visibleText : nil
    }

    var body: some View {
        ZStack {
            if let text {
                LyricPill(text: text, translation: model.visibleTranslation, style: settings.style)
                    .overlay {
                        if model.isMovingFloatingLine {
                            RoundedRectangle(cornerRadius: LyricStyle.cornerRadius)
                                .strokeBorder(.white.opacity(0.9), style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                        }
                    }
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(LyricStyle.lineChange, value: text)
        .animation(LyricStyle.lineChange, value: model.visibleTranslation)
    }
}
