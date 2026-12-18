import SwiftUI

/// The ready-made looks, each drawn in its own colours.
struct StylePicker: View {
    @Binding var style: LyricStyle

    var body: some View {
        HStack(spacing: 10) {
            ForEach(StylePreset.all) { preset in
                let isChosen = preset.matches(style)
                Button {
                    withAnimation(LyricStyle.lineChange) { style = preset.applied(to: style) }
                } label: {
                    VStack(spacing: 5) {
                        swatch(for: preset)
                            .overlay {
                                RoundedRectangle(cornerRadius: 10)
                                    .strokeBorder(isChosen ? Color.accentColor : .primary.opacity(0.15), lineWidth: isChosen ? 2.5 : 1)
                            }
                        Text(preset.name)
                            .font(.caption)
                            .foregroundStyle(isChosen ? .primary : .secondary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(preset.name) style")
                .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
    }

    private func swatch(for preset: StylePreset) -> some View {
        let look = preset.applied(to: LyricStyle())
        return ZStack {
            // Something behind, so see-through styles look see-through.
            LinearGradient(colors: [Color(red: 0.17, green: 0.35, blue: 0.46), Color(red: 0.78, green: 0.42, blue: 0.52)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            look.backgroundColor.color.opacity(look.backgroundOpacity)
            LyricText(text: "Aa", style: look, fontSize: 17)
        }
        .frame(width: 64, height: 40)
        .clipShape(.rect(cornerRadius: 10))
    }
}
