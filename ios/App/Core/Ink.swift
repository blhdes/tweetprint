import SwiftUI

/// The color of hashtags, mentions and sites inside the text. The words are
/// never cut or changed: only their color.
nonisolated struct Ink: Equatable {
    /// Where the choice is stored. Empty means no color, like the rest of the text.
    static let key = "inkHex"

    let hex: String

    init?(_ hex: String) {
        guard !hex.isEmpty else { return nil }
        self.hex = hex
    }

    /// Culla's palette: the ink, and how it's drawn on black and on white
    /// (bright yellow on white can't be read).
    static let palette: [(hex: String, onBlack: String, onWhite: String, name: LocalizedStringKey)] = [
        ("#FF2D78", "#FF2D78", "#D42560", "Pink"), ("#00B4FF", "#00B4FF", "#0088CC", "Blue"),
        ("#39FF14", "#30E612", "#1DAF00", "Green"), ("#BF00FF", "#BF00FF", "#9500CC", "Purple"),
        ("#FFE600", "#FFCC00", "#B88700", "Yellow"), ("#FF6600", "#FF6600", "#D45500", "Orange"),
        ("#00FFEE", "#00E6D6", "#008877", "Turquoise"), ("#FF0040", "#FF0040", "#CC0033", "Red"),
        ("#CCFF00", "#B8E600", "#6E9E00", "Lime"), ("#FF00FF", "#FF00FF", "#CC00CC", "Magenta"),
        ("#FF4500", "#FF4500", "#CC3600", "Vermilion"), ("#FFAA00", "#FFAA00", "#CC8500", "Amber"),
    ]

    /// A color of your own is used exactly as you picked it.
    func color(dark: Bool) -> Color {
        guard let known = Self.palette.first(where: { $0.hex == hex }) else { return Color(hex: hex) }
        return Color(hex: dark ? known.onBlack : known.onWhite)
    }

    /// `text` with its hashtags, mentions, $symbols and sites in this ink.
    static func paint(_ text: String, _ ink: Ink?, dark: Bool) -> AttributedString {
        var out = AttributedString(text)
        guard let ink else { return out }
        // Not after a letter, so an email address or "C#" stays as it is.
        let special = #/(?:^|[^\p{L}\p{N}_&/@#])([#＃][\p{L}\p{N}_]*\p{L}[\p{L}\p{N}_]*|@[A-Za-z0-9_]{1,30}|\$[A-Za-z]{1,6}\b|(?:[a-z0-9\-]+\.)+(?:com|org|net|gov|edu|io|co|tv|app|dev|es|cat|eu|uk|fr|de|it|pt|jp|br|mx|ar|me)\b)/#
        for match in text.matches(of: special) {
            guard let range = Range(match.1.startIndex..<match.1.endIndex, in: out) else { continue }
            out[range].foregroundColor = ink.color(dark: dark)
        }
        return out
    }
}

nonisolated extension Color {
    init(hex: String) {
        let value = UInt32(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0
        self.init(.sRGB, red: Double(value >> 16 & 255) / 255, green: Double(value >> 8 & 255) / 255, blue: Double(value & 255) / 255)
    }

    var hexString: String {
        let c = resolve(in: EnvironmentValues())
        func byte(_ v: Float) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", byte(c.red), byte(c.green), byte(c.blue))
    }
}
