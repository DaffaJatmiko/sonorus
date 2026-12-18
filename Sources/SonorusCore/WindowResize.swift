import CoreGraphics

/// Which edges of a window are being dragged. Two at once is a corner.
public struct ResizeEdges: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let left = ResizeEdges(rawValue: 1)
    public static let right = ResizeEdges(rawValue: 2)
    public static let top = ResizeEdges(rawValue: 4)
    public static let bottom = ResizeEdges(rawValue: 8)

    /// The edges under `point` in a window of `size`, with y going up as on the Mac's screen.
    /// Each corner is a square `corner` wide, easier to hit than the edges, as in ordinary windows.
    public init(at point: CGPoint, in size: CGSize, edge: CGFloat = 6, corner: CGFloat = 14, allowsHeight: Bool = true) {
        let nearLeft = point.x < edge, nearRight = point.x > size.width - edge
        let nearBottom = point.y < edge, nearTop = point.y > size.height - edge
        let inLeftCorner = point.x < corner, inRightCorner = point.x > size.width - corner
        let inBottomCorner = point.y < corner, inTopCorner = point.y > size.height - corner
        var edges: ResizeEdges = []
        if nearLeft || (inLeftCorner && (inTopCorner || inBottomCorner)) { edges.insert(.left) }
        if nearRight || (inRightCorner && (inTopCorner || inBottomCorner)) { edges.insert(.right) }
        if allowsHeight {
            if nearBottom || (inBottomCorner && (inLeftCorner || inRightCorner)) { edges.insert(.bottom) }
            if nearTop || (inTopCorner && (inLeftCorner || inRightCorner)) { edges.insert(.top) }
        }
        self = edges
    }

    /// `frame` after its `self` edges have been dragged by `delta`, kept within the limits.
    /// The edges not being dragged stay where they were.
    public func resize(_ frame: CGRect, by delta: CGVector,
                       widths: ClosedRange<CGFloat>, heights: ClosedRange<CGFloat>) -> CGRect {
        var width = frame.width, height = frame.height
        if contains(.left) { width -= delta.dx }
        if contains(.right) { width += delta.dx }
        if contains(.top) { height += delta.dy }
        if contains(.bottom) { height -= delta.dy }
        width = min(max(width, widths.lowerBound), widths.upperBound)
        height = min(max(height, heights.lowerBound), heights.upperBound)
        let x = contains(.left) ? frame.maxX - width : frame.minX
        let y = contains(.bottom) ? frame.maxY - height : frame.minY
        return CGRect(x: x, y: y, width: width, height: height)
    }
}
