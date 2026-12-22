import Foundation

public struct LyricLine: Equatable, Sendable {
    public var start: TimeInterval
    /// Empty when nobody is singing.
    public var text: String

    public init(start: TimeInterval, text: String) {
        self.start = start
        self.text = text
    }
}

public struct Lyrics: Equatable, Sendable {
    /// Sorted by start time.
    public let lines: [LyricLine]

    public init(lines: [LyricLine]) {
        self.lines = lines.enumerated()
            .sorted { ($0.element.start, $0.offset) < ($1.element.start, $1.offset) }
            .map(\.element)
    }

    /// Reads LRC text: one or more `[mm:ss.xx]` stamps in front of each line. Returns nil when
    /// nothing in it is timed.
    public init?(lrc: String) {
        let stamp = /\[(\d{1,3}):(\d{1,2}(?:\.\d{1,3})?)\]/
        let wordStamp = /<\d{1,3}:\d{1,2}(?:\.\d{1,3})?>\s?/
        var lines: [LyricLine] = []

        for row in lrc.split(whereSeparator: \.isNewline) {
            var rest = row.drop(while: \.isWhitespace)
            var starts: [TimeInterval] = []
            while let match = rest.prefixMatch(of: stamp) {
                if let minutes = Double(match.1), let seconds = Double(match.2) {
                    starts.append(minutes * 60 + seconds)
                }
                rest = rest[match.range.upperBound...].drop(while: \.isWhitespace)
            }
            let text = String(rest).replacing(wordStamp, with: "").trimmingCharacters(in: .whitespaces)
            lines += starts.map { LyricLine(start: $0, text: text) }
        }

        guard lines.contains(where: { !$0.text.isEmpty }) else { return nil }
        self.init(lines: lines)
    }

    /// The line being sung, or nil before the first one.
    public func line(at position: TimeInterval) -> LyricLine? {
        lineIndex(at: position).map { lines[$0] }
    }

    /// Where in `lines` the line being sung is, or nil before the first one.
    public func lineIndex(at position: TimeInterval) -> Int? {
        let next = firstIndex(after: position)
        return next > 0 ? next - 1 : nil
    }

    /// When the line after `position` starts, or nil once the last one is showing.
    public func nextStart(after position: TimeInterval) -> TimeInterval? {
        let next = firstIndex(after: position)
        return next < lines.count ? lines[next].start : nil
    }

    private func firstIndex(after position: TimeInterval) -> Int {
        var low = 0, high = lines.count
        while low < high {
            let middle = (low + high) / 2
            if lines[middle].start <= position { low = middle + 1 } else { high = middle }
        }
        return low
    }
}
