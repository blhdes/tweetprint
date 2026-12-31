import CoreGraphics
import Foundation

/// The marks around a quote. In a whole page they're tiny and pass for something else:
/// “Hola is read as ¿Hola, 'Hola or #Hola, and hola.” as holai.
nonisolated extension PostParser {
    /// Read again one row at a time, where they come out right. Only if a quote is
    /// missing one of its ends, and only the marks around the words are taken.
    func withQuotes(_ rows: [Line]) throws -> [Line] {
        var rows = rows
        // How much is seen around the row changes what a mark is read as.
        for (side, above) in [(1, 0.35), (1, 0.6), (0.3, 0.2)] as [(CGFloat, CGFloat)] {
            let texts = rows.map(\.text)
            guard Self.isHalfQuoted(texts) else { break }
            let marks = Self.count("«", texts) == Self.count("»", texts) ? "\"“”" : "«»"
            for (i, row) in rows.enumerated() {
                let place = row.box.insetBy(dx: -row.box.height * side, dy: -row.box.height * above)
                guard let picture = image.cropping(to: place.intersection(CGRect(x: 0, y: 0, width: width, height: CGFloat(map.height))).integral) else { continue }
                for again in try read(picture) { rows[i].text = Self.withMarks(rows[i].text, from: again.text, marks) }
            }
        }
        return rows
    }

    /// It opens and doesn't close, or the other way round.
    static func isHalfQuoted(_ rows: [String]) -> Bool {
        let text = rows.joined(separator: "\n")
        if count("\"“”", rows) % 2 == 1 || count("«", rows) != count("»", rows) { return true }
        // What an opening one can be read as, and nothing that closes it.
        if text.contains(anOpeningApostrophe), !text.contains(aClosingApostrophe) { return true }
        if text.contains(#/(?:^|\n)¿(?=\p{Lu})/#), !text.contains("?") { return true }
        if text.contains(#/(?:^|\n)¡(?=\p{Lu})/#), !text.contains("!") { return true }
        return text.contains(anOpeningI)
    }

    private static func count(_ marks: String, _ rows: [String]) -> Int { rows.reduce(0) { $0 + $1.count { marks.contains($0) } } }

    private static var anOpeningApostrophe: Regex<Substring> { #/(?:^|\s)['‘](?=\p{Lu})/# }
    private static var aClosingApostrophe: Regex<Substring> { #/['’](?=\W|$)/# }

    /// An "i" before a capital letter, except in Apple's names.
    private static var anOpeningI: Regex<Substring> { #/(?:^|\n)i(?!Phone|Pad|Pod|Mac|OS|Cloud|Tunes|Message|Movie)(?=\p{Lu})/# }

    /// The `marks` that `again` has around the words of `row`, if both say the same.
    static func withMarks(_ row: String, from again: String, _ marks: String = "\"“”") -> String {
        func mark(_ edge: Substring) -> Character? { edge.first { marks.contains($0) } }
        guard var mine = Edges(row), let theirs = Edges(again) else { return row }
        let words = letters(mine.words), other = letters(theirs.words)
        // A mark that passed for letters: “Hola, iHola. hola.”, holai or holaii.
        func passed(_ letters: Substring) -> Bool { (1...3).contains(letters.count) && letters.allSatisfy { "iIl1".contains($0) } }
        let opened = words.hasSuffix(other) && passed(words.dropLast(other.count)), closed = !opened && words.hasPrefix(other) && passed(words.dropFirst(other.count))
        guard words == other || opened || closed else { return row }
        if let opening = mark(theirs.before), mark(mine.before) == nil {
            // Instead of what it passed for, if there was something right before the word.
            if let last = mine.before.last, !last.isWhitespace, !theirs.before.contains(last) { mine.before.removeLast() }
            mine.before.append(opening)
            if opened { mine.words = mine.words.dropFirst(words.count - other.count).drop { !Self.isWord($0) } }
        } else if opened { return row }
        if mark(theirs.after) != nil, mark(mine.after) == nil {
            mine.after = theirs.after
            if closed { mine.words = Edges(mine.words.dropLast(words.count - other.count))?.words ?? mine.words }
        } else if closed { return row }
        return String(mine.before + mine.words + mine.after)
    }

    /// What's before the first letter, and after the last one.
    private struct Edges {
        var before: Substring, words: Substring, after: Substring

        init?(_ text: some StringProtocol) {
            let text = Substring(text)
            guard let first = text.firstIndex(where: isWord), let last = text.lastIndex(where: isWord) else { return nil }
            (before, words, after) = (text[..<first], text[first...last], text[text.index(after: last)...])
        }
    }

    private static func isWord(_ letter: Character) -> Bool { letter.isLetter || letter.isNumber || letter.isEmoji }
    private static func letters(_ text: Substring) -> String { String(text.filter { $0.isLetter || $0.isNumber }) }

    /// What's still open once the rows have been read again: a mark that closes, and before it
    /// one that passed for "'", "¿", "¡" or "i".
    func withQuote(_ text: String) -> String {
        guard Self.count("\"“”", [text]) % 2 == 1 else { return text }
        if !text.contains(Self.aClosingApostrophe), let opening = text.firstMatch(of: Self.anOpeningApostrophe) {
            return text.replacingCharacters(in: opening.range, with: opening.output.dropLast() + "\"")
        }
        guard !text.contains(#/[?!]/#) else { return text }
        return text.replacing(#/^(?:[¿¡]|i(?!Phone|Pad|Pod|Mac|OS|Cloud|Tunes|Message|Movie))(?=\p{Lu})/#, with: "\"")
    }
}
