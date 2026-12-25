import CoreGraphics

/// Vision doesn't know emojis: it leaves them out, or reads a letter or a sign
/// in their place. The color gives them away, or the size.
nonisolated extension PostParser {
    /// Hashtags, mentions and links have color too: the first two start with a
    /// mark, and a link is longer.
    func withoutEmoji(_ line: Line) -> Line {
        var runs: [[ScreenshotReader.Line.Piece]] = []
        for piece in line.loose where isEmoji(piece, in: line) {
            if let last = runs.last?.last, last.place.upperBound == piece.place.lowerBound, !piece.isMark { runs[runs.count - 1].append(piece) } else { runs.append([piece]) }
        }
        var line = line
        for run in runs.reversed() where run.count <= 3 && !run[0].isMark {
            let start = line.text.index(line.text.startIndex, offsetBy: run[0].place.lowerBound)
            if run[run.count - 1].place.upperBound >= line.text.count { line.lastWord = nil }
            line.text.removeSubrange(start..<line.text.index(start, offsetBy: run.map(\.place.count).reduce(0, +)))
        }
        line.text = line.text.split(separator: " ").joined(separator: " ")
        line.loose = []
        return line
    }

    /// A bit of color is enough: some emojis are almost white, and a letter has
    /// none. When Vision leaves an emoji out, its place goes to the letter
    /// beside it, and that one stays. So do the numbers people list things with.
    private func isEmoji(_ piece: ScreenshotReader.Line.Piece, in line: Line) -> Bool {
        let letters = line.text.dropFirst(piece.place.lowerBound).prefix(piece.place.count)
        if letters.allSatisfy(\.isNumber) { return false }
        // Vision's box can hold the edge of the rows around it.
        let middle = piece.box.insetBy(dx: 0, dy: piece.box.height / 4)
        return map.color(middle) > 0.1 && !map.holdsLetter(middle) || isHuge(letters, piece.box, in: line)
    }

    /// Some emojis are black and white, but no letter is as wide and as tall.
    private func isHuge(_ letters: Substring, _ box: CGRect, in line: Line) -> Bool {
        // In a short line there is no telling how wide a letter is.
        guard line.text.count >= 12, letters.allSatisfy({ $0.isASCII && !"%&WMmw".contains($0) || "•·●".contains($0) }) else { return false }
        let letter = line.box.width / CGFloat(line.text.count)
        // Vision's box can cut them, or hold the edge of the next letter.
        let drawn = map.blocks(in: box.insetBy(dx: 0, dy: -letter / 3)).filter { $0.width > letter / 5 }
        return drawn.count >= letters.count && drawn.allSatisfy { min($0.width, $0.height) > letter * 1.8 }
    }
}

nonisolated extension ScreenshotReader.Line {
    /// A bit of the text that could be an emoji, and where it is.
    struct Piece {
        let place: Range<Int>
        var box: CGRect
        /// It starts a hashtag, a mention or a price.
        let isMark: Bool
    }

    /// The words of one or two letters, the ones with only signs and, in
    /// Japanese and Chinese, which have no spaces, each letter.
    static func pieces(of text: String, at box: (Range<String.Index>) -> CGRect?) -> [Piece] {
        text.split(whereSeparator: \.isWhitespace).flatMap { word -> [Range<String.Index>] in
            if word.contains(where: \.isUnspaced) { return word.indices.map { $0..<text.index(after: $0) } }
            return word.count <= 2 || !word.contains { $0.isLetter || $0.isNumber } ? [word.startIndex..<word.endIndex] : []
        }.compactMap { range in
            let start = text.distance(from: text.startIndex, to: range.lowerBound), piece = text[range]
            return box(range).map { Piece(place: start..<start + piece.count, box: $0, isMark: "#＃@＠$".contains(piece.first ?? " ")) }
        }
    }

    /// The same bits, after changing one stretch of the text for a longer or
    /// a shorter one.
    func pieces(changing place: Range<Int>, by letters: Int) -> [Piece] {
        loose.compactMap { piece in
            if piece.place.upperBound <= place.lowerBound { return piece }
            guard piece.place.lowerBound >= place.upperBound else { return nil }
            return Piece(place: piece.place.lowerBound + letters..<piece.place.upperBound + letters, box: piece.box, isMark: piece.isMark)
        }
    }
}
