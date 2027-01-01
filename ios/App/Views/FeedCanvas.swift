import SwiftUI

/// One post of the wall with a single column: from edge to edge, with no frame, and as tall
/// as what it says. The letters are the same size in all of them, so it reads as a feed, and
/// a long post doesn't have the line breaks of its image. In points of a screen 402 wide.
struct FeedCanvas: View {
    static let width: CGFloat = 402
    private static let u = width / 100, air: CGFloat = 28, margin: CGFloat = 24, gap = 5 * u

    let content: PostContent
    let style: PostStyle
    let dark: Bool
    let look: Look

    private let words: FittedWords?
    private let photo: CGFloat
    let height: CGFloat

    init(content: PostContent, style: PostStyle, dark: Bool, look: Look) {
        (self.content, self.style, self.dark, self.look) = (content, style, dark, look)
        // From edge to edge, and never cropped.
        photo = content.photo.map { Self.width * CGFloat($0.height) / CGFloat($0.width) } ?? 0
        let most = PostStyle.classic.maxSize * look.size.scale * style.feedSize * Self.u
        let fitter = WordFitter(text: content.text, face: style.feedFace(look.font), width: Self.width - 2 * Self.margin, u: Self.u)
        words = content.text.isEmpty ? nil : fitter.fit(height: .infinity, room: .infinity, max: most, isBalanced: false)
        let written = words.map { (CGFloat($0.lines.count) * (FittedWords.capHeight + style.feedLeading) - style.feedLeading) * $0.size } ?? 0
        let pieces = [Self.authorHeight(content, style), written, photo].filter { $0 > 0 }
        height = pieces.reduce(0, +) + CGFloat(max(0, pieces.count - 1)) * Self.gap + 2 * Self.air
    }

    /// Classic has the author on top, and the other two at the foot, like in their images.
    /// In Instagram the photo leads.
    var body: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            if style == .classic { author }
            if content.isInstagram { picture }
            if let words { lines(words) }
            if !content.isInstagram { picture }
            if style != .classic { author }
        }
        .foregroundStyle(dark ? .white : .black)
        .frame(width: Self.width, height: height - 2 * Self.air, alignment: .topLeading)
        .frame(width: Self.width, height: height)
        .background(Color.paper(dark: dark))
    }

    // MARK: Parts

    private var muted: Color { Color(white: dark ? 0.62 : 0.4) }

    @ViewBuilder private var author: some View {
        let height = Self.authorHeight(content, style)
        if height > 0 {
            HStack(spacing: (style == .poster ? 2.2 : 2.6) * Self.u) {
                if style != .mono, let avatar = content.avatar {
                    Image(decorative: avatar, scale: 1).resizable().interpolation(.high).scaledToFill()
                        .frame(width: height, height: height)
                        .clipShape(.circle)
                }
                if style == .classic { names } else {
                    signed(content.user, style.signatureFace(look.font), style.signatureSize).foregroundStyle(style == .mono ? muted : dark ? .white : .black)
                }
            }
            .frame(height: height)
            .padding(.horizontal, Self.margin)
        }
    }

    /// In Instagram there's only the user, and it goes as big as a name.
    private var names: some View {
        let title = content.isInstagram ? content.user : content.name, face = style.face(look.font)
        return VStack(alignment: .leading, spacing: 1.5 * Self.u) {
            if !title.isEmpty { signed(title, Typeface(choice: face.choice, weight: .bold), 3.4) }
            if !content.isInstagram, !content.handle.isEmpty { signed(content.user, face, 3.1, hasBadge: title.isEmpty).foregroundStyle(muted) }
        }
    }

    private func signed(_ text: String, _ face: Typeface, _ size: CGFloat, hasBadge: Bool = true) -> some View {
        HStack(spacing: 0) {
            OneLine(text: AttributedString(text), face: face, size: size * Self.u)
            if hasBadge, let badge = content.badge { BadgeMark(badge: badge, letters: size * Self.u) }
        }
    }

    private func lines(_ words: FittedWords) -> some View {
        let face = style.feedFace(look.font)
        return VStack(alignment: .leading, spacing: face.leading * words.size) {
            ForEach(Array(words.lines.enumerated()), id: \.offset) { _, text in
                OneLine(text: Ink.paint(text, look.ink, dark: dark), face: face, size: words.size).fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal, Self.margin)
    }

    @ViewBuilder private var picture: some View {
        if let picture = content.photo {
            Image(decorative: picture, scale: 1).resizable().interpolation(.high).frame(width: Self.width, height: photo)
        }
    }

    private static func authorHeight(_ content: PostContent, _ style: PostStyle) -> CGFloat {
        switch style {
        case .classic: content.name.isEmpty && content.handle.isEmpty ? 0 : 9 * u
        case .poster: content.handle.isEmpty ? 0 : (content.avatar == nil ? FittedWords.capHeight * style.signatureSize : 7) * u
        case .mono: content.handle.isEmpty ? 0 : FittedWords.capHeight * style.signatureSize * u
        }
    }
}

extension FeedCanvas {
    /// In whole points: see `WallPlan.dots`.
    func height(at width: CGFloat) -> CGFloat { (height * width / Self.width).rounded(.up) }

    /// At the width of the screen.
    func scaled(to width: CGFloat) -> some View {
        scaleEffect(width / Self.width, anchor: .topLeading)
            .frame(width: width, height: height(at: width), alignment: .topLeading)
            .background(Color.paper(dark: dark))
    }
}

/// How each style writes in the feed: with the sizes of the strips to print.
private extension PostStyle {
    var feedSize: CGFloat { switch self { case .classic: 1; case .poster: 1.5; case .mono: 0.94 } }
    var feedLeading: CGFloat { switch self { case .classic: 0.62; case .poster: 0.42; case .mono: 0.72 } }

    func feedFace(_ font: FontChoice) -> Typeface {
        var face = face(font)
        face.leading = feedLeading
        return face
    }
}
