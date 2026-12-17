import SwiftUI

/// Everything about how lyrics look and move. Change it here and every place that shows lyrics follows.
struct LyricStyle {
    var font = Font.system(size: 26, weight: .semibold, design: .rounded)
    var textColor = Color.white
    /// Laid over the glass, so white text stays readable on top of a white window.
    var tint = Color.black.opacity(0.5)
    var padding = EdgeInsets(top: 12, leading: 28, bottom: 13, trailing: 28)
    var cornerRadius: CGFloat = 28
    var lineChange = Animation.smooth(duration: 0.35)

    static let standard = LyricStyle()
}
