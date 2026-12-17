import Testing
@testable import SonorusCore

@Suite struct ShorteningTests {
    @Test(arguments: [
        ("Short line", 20, "Short line"),
        ("Exactly ten", 11, "Exactly ten"),
        ("City lights are humming low", 20, "City lights are…"),
        ("City lights are humming low", 12, "City lights…"),
        ("I supercalifragilistic", 12, "I supercali…"),
        ("아무말도하지않고그냥걸었어", 8, "아무말도하지않…"),
    ])
    func cutsAtWords(text: String, limit: Int, expected: String) {
        #expect(text.shortened(to: limit) == expected)
        #expect(text.shortened(to: limit).count <= limit)
    }
}
