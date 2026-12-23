import Foundation

/// Takes links out of the text, with the same rule as the console version
/// (src/render/clean.rs): a link that closes a line goes; inside a sentence
/// only its site stays, so the sentence still makes sense.
nonisolated enum LinkCleaner {
    static func clean(_ text: String) -> String {
        let lines = text.components(separatedBy: "\n").map { line -> String in
            var words = line.components(separatedBy: " ").filter { !$0.isEmpty }
            while let last = words.last, site(of: last) != nil { words.removeLast() }
            return words.map { site(of: $0) ?? $0 }.joined(separator: " ")
        }
        var out: [String] = []
        for line in lines where !(line.isEmpty && (out.last?.isEmpty ?? true)) { out.append(line) }
        return out.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func isLink(_ word: String) -> Bool { site(of: word) != nil }

    /// "nasa.gov" for "https://www.nasa.gov/live…"; nil if it isn't a link.
    /// A bare "nasa.gov" counts only with a path, so "fin.Luego" is safe.
    private static func site(of word: String) -> String? {
        let pattern = #/(?:https?://)?(?:www\.)?((?:[A-Za-z0-9\-]+\.)+[A-Za-z]{2,})(/\S*)?/#
        guard let match = word.wholeMatch(of: pattern), word.hasPrefix("http") || word.hasPrefix("www.") || match.2 != nil else { return nil }
        return String(match.1)
    }
}
