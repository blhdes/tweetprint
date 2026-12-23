import Foundation

/// Finds a tweet by its words or its author, in any order, with or without
/// accents and capitals: "abuela ejemplo2" finds @ejemplo2 talking about hers.
nonisolated enum Search {
    static func matches(_ query: String, text: String, name: String, handle: String) -> Bool {
        let place = plain("\(text) \(name) @\(handle)")
        return words(query).allSatisfy { place.contains($0) }
    }

    static func words(_ query: String) -> [String] {
        plain(query).split(whereSeparator: \.isWhitespace).map(String.init)
    }

    private static func plain(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: nil)
    }
}
