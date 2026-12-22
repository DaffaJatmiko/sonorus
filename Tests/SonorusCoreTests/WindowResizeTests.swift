import CoreGraphics
import SonorusCore
import Testing

@Suite struct WindowResizeTests {
    let size = CGSize(width: 300, height: 200)

    @Test func findsTheEdgesUnderThePointer() {
        #expect(ResizeEdges(at: CGPoint(x: 150, y: 100), in: size) == [])
        #expect(ResizeEdges(at: CGPoint(x: 2, y: 100), in: size) == .left)
        #expect(ResizeEdges(at: CGPoint(x: 298, y: 100), in: size) == .right)
        #expect(ResizeEdges(at: CGPoint(x: 150, y: 199), in: size) == .top)
        #expect(ResizeEdges(at: CGPoint(x: 296, y: 2), in: size) == [.right, .bottom])
        // Corners reach further along the edge than the edge is thick.
        #expect(ResizeEdges(at: CGPoint(x: 290, y: 2), in: size) == [.right, .bottom])
        // Anywhere in the corner's square, not only along its edges.
        #expect(ResizeEdges(at: CGPoint(x: 290, y: 10), in: size) == [.right, .bottom])
        #expect(ResizeEdges(at: CGPoint(x: 20, y: 100), in: size) == [])
    }

    @Test func ignoresTopAndBottomWhenHeightIsFixed() {
        #expect(ResizeEdges(at: CGPoint(x: 150, y: 199), in: size, allowsHeight: false) == [])
        #expect(ResizeEdges(at: CGPoint(x: 296, y: 2), in: size, allowsHeight: false) == .right)
    }

    @Test func keepsTheOppositeEdgesInPlace() {
        let frame = CGRect(x: 100, y: 100, width: 300, height: 200)
        let limits = (widths: CGFloat(240)...640, heights: CGFloat(180)...900)
        let wider = ResizeEdges.left.resize(frame, by: CGVector(dx: -50, dy: 0), widths: limits.widths, heights: limits.heights)
        #expect(wider == CGRect(x: 50, y: 100, width: 350, height: 200))
        let taller = ResizeEdges.bottom.resize(frame, by: CGVector(dx: 0, dy: -40), widths: limits.widths, heights: limits.heights)
        #expect(taller == CGRect(x: 100, y: 60, width: 300, height: 240))
        // Too small: stops at the limit, still anchored on the right.
        let narrow = ResizeEdges.left.resize(frame, by: CGVector(dx: 200, dy: 0), widths: limits.widths, heights: limits.heights)
        #expect(narrow == CGRect(x: 160, y: 100, width: 240, height: 200))
    }
}
