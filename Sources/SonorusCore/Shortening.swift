extension String {
    /// Cuts after a whole word where it can, and ends with "…". The result is at most `limit` characters.
    public func shortened(to limit: Int) -> String {
        guard count > limit else { return self }
        let start = prefix(limit - 1)
        // A space close to the start would throw most of the line away, as would having no spaces at all.
        let wordEnd = self[start.endIndex] == " " ? start.endIndex : start.lastIndex(of: " ")
        let cut = wordEnd.flatMap { start.distance(from: start.startIndex, to: $0) >= limit / 2 ? start[..<$0] : nil }
        return (cut ?? start) + "…"
    }
}
