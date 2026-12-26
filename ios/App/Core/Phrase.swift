import Foundation
import NaturalLanguage

/// What a finger can pick in a post: its sentences and its words.
nonisolated struct PhrasePicker {
    let text: String
    let sentences: [Range<String.Index>]
    /// With their punctuation. Where there are no spaces, as in Japanese, what
    /// iOS takes for a word.
    let words: [Range<String.Index>]

    init(_ text: String) {
        self.text = text
        sentences = text.split(whereSeparator: \.isNewline).flatMap { line in
            Self.split(line[(line.prefixMatch(of: Self.marker)?.range.upperBound ?? line.startIndex)...], by: .sentence)
        }
        words = text.split(whereSeparator: \.isWhitespace).flatMap {
            $0.contains(where: \.isUnspaced) ? Self.split($0, by: .word) : [$0.startIndex..<$0.endIndex]
        }
    }

    /// The sentence that a word is in. The number of a point is in the one it goes with.
    func sentence(with word: Range<String.Index>) -> Range<String.Index> {
        sentences.first { $0.upperBound > word.lowerBound } ?? word
    }

    /// What's kept, or nil if it's all there is. If it ends halfway through a
    /// sentence, without the comma it would be left hanging from.
    func phrase(_ range: Range<String.Index>) -> String? {
        guard let first = words.first, let last = words.last, range.lowerBound > first.lowerBound || range.upperBound < last.upperBound else { return nil }
        var phrase = String(text[range])
        if !sentences.contains(where: { $0.upperBound == range.upperBound }) { phrase = phrase.trimmingCharacters(in: Self.hanging) }
        return phrase.isEmpty ? nil : phrase
    }

    /// The same phrase after `old` is corrected into `new`, in whole words. Nil if it's gone.
    static func follow(_ phrase: String, from old: String, to new: String) -> String? {
        guard let place = old.range(of: phrase, options: .literal) else { return nil }
        let (before, after) = (Array(old), Array(new)), moved = after.count - before.count
        let start = old.distance(from: old.startIndex, to: place.lowerBound), end = start + phrase.count
        // What was typed over is what's left between the same start and the same end.
        let same = zip(before, after).prefix { $0 == $1 }.count
        let rest = before.count - zip(before[same...].reversed(), after[same...].reversed()).prefix { $0 == $1 }.count
        let from = start <= same ? start : start >= rest ? start + moved : same
        // At the very end, what's added is part of it.
        let to = end == before.count ? after.count : end <= same ? end : end >= rest ? end + moved : rest + moved
        guard from < to else { return nil }
        let picker = PhrasePicker(new), kept = new.index(new.startIndex, offsetBy: from)..<new.index(new.startIndex, offsetBy: to)
        let words = picker.words.filter { $0.overlaps(kept) }
        guard let first = words.first, let last = words.last else { return nil }
        return picker.phrase(first.lowerBound..<last.upperBound)
    }

    /// «2.» or «•», at the start of each point of a list: alone it says nothing.
    private static var marker: Regex<Substring> { #/\s*(?:[•·▪◦*–-]|\d{1,2}[.)])\s+/# }
    private static let hanging = CharacterSet(charactersIn: ",;:，、；：").union(.whitespacesAndNewlines)

    /// Each piece goes on until the next one, so what closes it stays with it,
    /// and what opens the next one goes with the next.
    private static func split(_ part: Substring, by unit: NLTokenUnit) -> [Range<String.Index>] {
        let text = part.base, tokenizer = NLTokenizer(unit: unit)
        tokenizer.string = text
        let starts = tokenizer.tokens(for: part.startIndex..<part.endIndex).map(\.lowerBound).dropFirst().map { start in
            var start = start
            while start > part.startIndex, text[text.index(before: start)].opens { start = text.index(before: start) }
            return start
        }
        let edges = [part.startIndex] + starts + [part.endIndex]
        return zip(edges, edges.dropFirst()).compactMap { from, to in
            guard from < to, let first = text[from..<to].firstIndex(where: { !$0.isWhitespace }), let last = text[from..<to].lastIndex(where: { !$0.isWhitespace }) else { return nil }
            return first..<text.index(after: last)
        }
    }
}

private extension Character {
    /// «, (, ¿, 「…
    nonisolated var opens: Bool {
        guard let kind = unicodeScalars.first?.properties.generalCategory else { return false }
        return kind == .openPunctuation || kind == .initialPunctuation || self == "¿" || self == "¡"
    }
}
