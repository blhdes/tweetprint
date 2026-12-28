import SwiftUI

/// A whole tweet in the space of a widget: the words as big as they fit, and
/// who wrote them. If they'd be too small to read, it doesn't fit.
struct WidgetTweet: View {
    struct Space {
        let size: CGSize
        /// The Lock Screen has no colors or pictures.
        var isLockScreen = false

        /// Points.
        static let readable: CGFloat = 12
        var foot: CGFloat { isLockScreen ? 11 : 20 }
        var gap: CGFloat { isLockScreen ? 6 : 12 }
        func biggest(_ style: PostStyle) -> CGFloat {
            if isLockScreen { return 15 }
            return max(20, size.width * 0.1) * (style == .poster ? 1.25 : 1)
        }
    }

    let tweet: Shelf.Tweet
    let space: Space
    let dark: Bool
    let look: Look

    private var style: PostStyle { PostStyle(rawValue: tweet.style) ?? .classic }
    /// As in the image: never in Mono, and nobody's picture once their name is erased.
    private var hasPicture: Bool {
        if space.isLockScreen { return false }
        return switch style {
        case .classic: !tweet.name.isEmpty || !tweet.handle.isEmpty
        case .poster: !tweet.handle.isEmpty
        case .mono: false
        }
    }

    static func fits(_ tweet: Shelf.Tweet, in space: Space, look: Look) -> Bool {
        fitted(tweet, space, look) != nil
    }

    private static func fitted(_ tweet: Shelf.Tweet, _ space: Space, _ look: Look) -> FittedWords? {
        let style = PostStyle(rawValue: tweet.style) ?? .classic, face = style.face(look.font)
        let height = space.size.height - space.foot - space.gap
        let words = WordFitter(text: tweet.text, face: face, width: space.size.width, u: 1).fit(height: height, room: height, max: space.biggest(style))
        return words.size >= Space.readable ? words : nil
    }

    var body: some View {
        let face = style.face(look.font)
        VStack(alignment: .leading, spacing: 0) {
            if let words = Self.fitted(tweet, space, look) {
                VStack(alignment: .leading, spacing: face.leading * words.size) {
                    ForEach(Array(words.lines.enumerated()), id: \.offset) { _, line in
                        OneLine(text: space.isLockScreen ? AttributedString(line) : Ink.paint(line, look.ink, dark: dark), face: face, size: words.size)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                }
            }
            Spacer(minLength: space.gap)
            HStack(spacing: 6) {
                if hasPicture, let avatar = tweet.avatar.flatMap(CGImage.decode) {
                    Image(decorative: avatar, scale: 1).resizable().scaledToFill().frame(width: space.foot, height: space.foot).clipShape(.circle)
                }
                if !tweet.handle.isEmpty {
                    HStack(spacing: 0) {
                        OneLine(text: AttributedString("@" + tweet.handle), face: style.signatureFace(look.font), size: 11).opacity(0.6)
                        if let badge = tweet.badge, !space.isLockScreen { BadgeMark(badge: badge, letters: 11) }
                    }
                }
            }
            .frame(height: space.foot)
        }
        .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
        .foregroundStyle(space.isLockScreen ? Color.primary : dark ? .white : .black)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: tweet.text))
        .accessibilityValue(Text(verbatim: tweet.name))
    }
}
