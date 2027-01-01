import CoreText
import Foundation
import Synchronization

/// How a style writes. Tracking and leading are in em (1 = the text size).
nonisolated struct Typeface: Hashable {
    enum Weight: String { case regular = "Regular", medium = "Medium", semibold = "SemiBold", bold = "Bold" }

    /// Nil is JetBrains Mono, the one of the Mono style.
    var choice: FontChoice?
    var weight = Weight.regular
    var tracking: CGFloat = 0
    var leading: CGFloat = 0.5

    func font(_ size: CGFloat) -> CTFont {
        choice?.font(size, weight) ?? CTFontCreateWithName("JetBrainsMono-Regular" as CFString, size, nil)
    }
}

/// The words, already cut into lines at the biggest size that fits.
nonisolated struct FittedWords {
    /// Height of a capital letter, in em. Lines are measured with it, so an
    /// emoji doesn't push its line away from the others.
    static let capHeight: CGFloat = 0.73

    var size: CGFloat
    var lines: [String]
}

/// Same rules as `words` in templates/common.typ.
nonisolated struct WordFitter: Hashable {
    let text: String
    let face: Typeface
    let width: CGFloat
    /// One percent of the page width.
    let u: CGFloat
    /// How narrow a paragraph may get so that its lines are alike, as part of the width.
    var narrowest: CGFloat = 0.4

    /// As big as fits in `height`, up to `max`. If that is hard to read
    /// (a very long post), the words may use all of `room`.
    func fit(height: CGFloat, room: CGFloat, max: CGFloat, isBalanced: Bool = true) -> FittedWords {
        let wanted = Wanted(fitter: self, height: height, room: room, max: max, isBalanced: isBalanced)
        if let known = Self.known.withLock({ $0[wanted] }) { return known }
        let found = measured(height: height, room: room, max: max, isBalanced: isBalanced)
        Self.known.withLock { known in
            if known.count >= 2_000 { known.removeAll() }
            known[wanted] = found
        }
        return found
    }

    /// Up to 7 milliseconds for a long post, and pinching the wall draws eighty at once: the
    /// same words in the same place are measured only once.
    private struct Wanted: Hashable {
        let fitter: WordFitter
        let height: CGFloat, room: CGFloat, max: CGFloat
        let isBalanced: Bool
    }
    private static let known = Mutex<[Wanted: FittedWords]>([:])

    private func measured(height: CGFloat, room: CGFloat, max: CGFloat, isBalanced: Bool) -> FittedWords {
        // Measured again each time: San Francisco spaces its letters more when
        // it's smaller, so the width doesn't shrink as much as the size.
        var limit = max
        for _ in 0..<5 {
            let widest = widestWord(of: text, at: limit)
            if widest <= width { break }
            limit *= width * 0.998 / widest
        }
        var size = biggest(upTo: limit, height)
        if size < readable { size = biggest(upTo: min(limit, readable), room) }
        return FittedWords(size: size, lines: paragraphs.flatMap { isBalanced ? balanced($0, size) : lines($0, size, width) })
    }

    /// The smallest letter that isn't hard to read, in u.
    static let smallest: CGFloat = 3.2
    private var readable: CGFloat { Self.smallest * u }
    /// What all the words take with it.
    var readableHeight: CGFloat { height(at: readable) }

    /// One line as it's written, to know where each of its letters is.
    func line(_ text: String, at size: CGFloat) -> CTLine { CTLineCreateWithAttributedString(attributed(text, size)) }

    private var paragraphs: [String] { text.components(separatedBy: "\n") }

    private func height(at size: CGFloat) -> CGFloat {
        let count = CGFloat(paragraphs.reduce(0) { $0 + lines($1, size, width).count })
        return (count * FittedWords.capHeight + (count - 1) * face.leading) * size
    }

    private func biggest(upTo max: CGFloat, _ height: CGFloat) -> CGFloat {
        func fits(_ size: CGFloat) -> Bool { self.height(at: size) <= height }
        if fits(max) { return max }
        var (low, high) = (0.8 * u, max)
        for _ in 0..<9 {
            let middle = (low + high) / 2
            if fits(middle) { low = middle } else { high = middle }
        }
        return low
    }

    /// The narrowest width that keeps the number of lines, so the last one
    /// never holds a single lonely word.
    private func balanced(_ paragraph: String, _ size: CGFloat) -> [String] {
        let best = lines(paragraph, size, width)
        guard best.count > 1 else { return best }
        // Never narrower than its longest word, or the word would be split.
        var (low, high) = (Swift.max(width * narrowest, widestWord(of: paragraph, at: size)), width)
        guard low < high else { return best }
        for _ in 0..<9 {
            let middle = (low + high) / 2
            if lines(paragraph, size, middle).count > best.count { low = middle } else { high = middle }
        }
        return lines(paragraph, size, high)
    }

    private func lines(_ paragraph: String, _ size: CGFloat, _ width: CGFloat) -> [String] {
        guard !paragraph.isEmpty else { return [""] }
        let written = attributed(Self.glued(paragraph), size), all = paragraph as NSString
        let typesetter = CTTypesetterCreateWithAttributedString(written)
        var out: [String] = [], start = 0
        while start < all.length {
            let count = Swift.max(1, CTTypesetterSuggestLineBreak(typesetter, start, Double(width)))
            out.append(all.substring(with: NSRange(location: start, length: count)).trimmingCharacters(in: .whitespaces))
            start += count
        }
        return out
    }

    /// The same text, letter by letter, so that no line starts with what closes the one
    /// before: the space in «souci !» and « ainsi » doesn't break, and the “ that closes
    /// a „ isn't taken for one that opens. Only for measuring: what's drawn is the original.
    static func glued(_ text: String) -> String {
        let (space, solid) = (UInt16(0x20), UInt16(0xA0))
        var units = Array(text.utf16), isOpen = false
        func isLetter(_ i: Int) -> Bool { units.indices.contains(i) && Unicode.Scalar(units[i]).map(CharacterSet.alphanumerics.contains) ?? true }
        for i in units.indices {
            switch units[i] {
            case 0x201E: isOpen = true
            case 0x201C where isOpen: (units[i], isOpen) = (0x201D, false)
            case space where i > 0 && i + 1 < units.count:
                let (before, after) = (units[i - 1], units[i + 1])
                // In German they can go the other way round, »so«, and there the space breaks.
                let opens = before == 0xAB && !isLetter(i - 2), closes = after == 0xBB && !isLetter(i + 2)
                if opens || closes || "!?:;".utf16.contains(after) { units[i] = solid }
            default: break
            }
        }
        return String(decoding: units, as: UTF16.self)
    }

    /// A long word can't be split, so it has to fit in one line. Japanese,
    /// Chinese and Korean break anywhere: no limit there.
    private func widestWord(of text: String, at size: CGFloat) -> CGFloat {
        let between = CharacterSet.whitespacesAndNewlines.subtracting(CharacterSet(charactersIn: "\u{A0}\u{202F}")).union(CharacterSet(charactersIn: "-"))
        return Self.glued(text).components(separatedBy: between)
            .filter { $0.firstMatch(of: #/[\u{3000}-\u{9fff}\u{ac00}-\u{d7af}\u{ff00}-\u{ffef}]/#) == nil }
            .map { CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(attributed($0, size)), nil, nil, nil)) }
            .max() ?? 0
    }

    private func attributed(_ string: String, _ size: CGFloat) -> CFAttributedString {
        NSAttributedString(string: string, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): face.font(size),
            NSAttributedString.Key(kCTTrackingAttributeName as String): face.tracking * size,
        ])
    }
}
