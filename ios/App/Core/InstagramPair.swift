import Foundation

/// Instagram cuts the words of a post after a line: the photo comes in one screenshot and
/// all the words, once opened, in another. This tells whether two of them are of the same post.
nonisolated enum InstagramPair {
    /// The user, without what's easily misread.
    static func user(_ handle: String) -> String { handle.lowercased().filter { !"._ ".contains($0) } }

    /// `opening` is what's seen of the words under the photo. A few letters can be misread
    /// in one and not in the other.
    static func starts(_ text: String, with opening: String) -> Bool {
        let seen = letters(opening)
        // With less, two posts of the same person can start the same.
        guard seen.count >= 6 else { return false }
        let slips = seen.count / 6, all = letters(text).prefix(seen.count + slips)
        // How many letters have to change to go from what's seen to each start of the text.
        var row = Array(0...all.count)
        for (i, letter) in seen.enumerated() {
            var before = row[0]
            row[0] = i + 1
            for (j, other) in all.enumerated() {
                let change = before + (letter == other ? 0 : 1)
                before = row[j + 1]
                row[j + 1] = min(change, before + 1, row[j] + 1)
            }
        }
        return row.contains { $0 <= slips }
    }

    /// Only letters and numbers, and the same one for those that look alike.
    private static func letters(_ text: String) -> [Character] {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil).compactMap { letter in
            switch letter {
            case "o": "0"
            case "i", "l": "1"
            default: letter.isLetter || letter.isNumber ? letter : nil
            }
        }
    }
}
