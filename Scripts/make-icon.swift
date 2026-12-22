// Draws the app icon and writes Support/AppIcon.icns. Run with Scripts/make-icon.sh after changing it.
import AppKit
import SwiftUI

/// Lyric lines on a night-purple tile: the current line bright, the ones around it faded.
struct Icon: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 185, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(red: 0.13, green: 0.09, blue: 0.33), Color(red: 0.45, green: 0.17, blue: 0.58), Color(red: 0.93, green: 0.36, blue: 0.47)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
                .overlay(
                    RadialGradient(colors: [.white.opacity(0.22), .clear], center: .topLeading, startRadius: 0, endRadius: 700)
                        .clipShape(RoundedRectangle(cornerRadius: 185, style: .continuous))
                )
                .frame(width: 824, height: 824)
                .shadow(color: .black.opacity(0.35), radius: 14, y: 10)
            VStack(alignment: .leading, spacing: 58) {
                Capsule().fill(.white.opacity(0.3)).frame(width: 420, height: 58)
                    .padding(.leading, 150)
                HStack(spacing: 40) {
                    Image(systemName: "music.note")
                        .resizable().scaledToFit()
                        .fontWeight(.bold)
                        .frame(width: 110, height: 150)
                    Capsule().frame(width: 450, height: 92)
                }
                .foregroundStyle(.white)
                .shadow(color: .white.opacity(0.5), radius: 26)
                Capsule().fill(.white.opacity(0.3)).frame(width: 330, height: 58)
                    .padding(.leading, 150)
            }
            .offset(x: -6)
        }
        .frame(width: 1024, height: 1024)
    }
}

@MainActor func drawIcon(to output: URL) throws {
    let renderer = ImageRenderer(content: Icon())
    renderer.scale = 1
    guard let image = renderer.cgImage,
          let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
        fatalError("Couldn't draw the icon")
    }
    try png.write(to: output)
}

try MainActor.assumeIsolated { try drawIcon(to: URL(fileURLWithPath: CommandLine.arguments[1])) }
