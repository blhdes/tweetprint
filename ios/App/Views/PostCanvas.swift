import SwiftUI

/// The image itself. It is always laid out at the same width and then scaled,
/// so the wall, the editor and the exported file have identical line breaks.
struct PostCanvas: View {
    static let width: CGFloat = 440

    let content: PostContent
    let style: PostStyle
    var format = PageFormat.portrait
    /// Height divided by width, when it isn't one of the formats: a piece of a sheet.
    var shape: CGFloat?
    let dark: Bool
    /// The font, the size of the words, and the color of hashtags and mentions.
    var look = Look()

    private var face: Typeface { style.face(look.font) }
    private var u: CGFloat { Self.width / 100 }
    private var ratio: CGFloat { shape ?? format.ratio }
    private var height: CGFloat { Self.width * ratio }
    private var column: CGFloat { Self.width - 2 * style.margin * u }
    /// Stories get more: Instagram covers the top and bottom with its buttons.
    private var marginY: CGFloat { ratio > 1.7 ? max(style.margin * u, 0.13 * height) : style.margin * u }
    /// What the author takes: at the top in Classic, at the foot in the others.
    private var head: CGFloat { content.name.isEmpty && content.handle.isEmpty ? 0 : 15 * u }
    private var foot: CGFloat { content.handle.isEmpty ? 0 : (signed == nil ? FittedWords.capHeight * style.signatureSize : 7) * u }
    /// The picture beside the user at the foot, only in Poster. Erasing the user takes it away too.
    private var signed: CGImage? { style == .poster && !content.handle.isEmpty ? content.avatar : nil }
    /// What's left for the words and the photo.
    private var space: CGFloat { height - 2 * marginY - (style == .classic ? head : 8 * u + foot) }
    /// How big the letters come out, in u. Nil without words.
    var letterSize: CGFloat? { fitted().words.map { $0.size / u } }
    /// In Classic, all that goes in the middle of the page: the author, the words and the photo.
    var blockHeight: CGFloat {
        let (words, photo) = fitted()
        let letters = words.map { (CGFloat($0.lines.count) * (FittedWords.capHeight + face.leading) - face.leading) * $0.size } ?? 0
        return head + letters + photo.height + (letters > 0 && photo.height > 0 ? photoGap : 0)
    }
    /// The photo leads and the words go under it.
    private var isPhotoFirst: Bool { content.isInstagram && content.photo != nil }
    private var photoGap: CGFloat { (isPhotoFirst ? PhotoFirst.gap : style.photoGap) * u }
    private var photoRadius: CGFloat { (isPhotoFirst ? PhotoFirst.radius : style.photoRadius) * u }
    private var textColor: Color { dark ? .white : .black }
    private var muted: Color { Color(white: dark ? 0.62 : 0.4) }

    var body: some View {
        Group {
            if style == .classic { classic } else { signedAtTheBottom }
        }
        .foregroundStyle(textColor)
        .frame(width: column, height: height - 2 * marginY)
        .frame(width: Self.width, height: height)
        .background(dark ? Color.black : .white)
    }

    // MARK: Styles

    /// Still looks like a post: picture and name, then the words.
    private var classic: some View {
        VStack(alignment: .leading, spacing: 0) {
            if head > 0 {
                author.frame(height: 9 * u)
                Color.clear.frame(height: 6 * u)
            }
            words
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    /// In Instagram there's only the user, and it goes as big as a name.
    private var title: String { content.isInstagram ? content.user : content.name }

    private var author: some View {
        HStack(spacing: 2.6 * u) {
            if let avatar = content.avatar { round(avatar, 9 * u) }
            VStack(alignment: .leading, spacing: 1.5 * u) {
                if !title.isEmpty {
                    HStack(spacing: 0) {
                        line(title, Typeface(choice: face.choice, weight: .bold), 3.4 * u)
                        if let badge = content.badge { BadgeMark(badge: badge, letters: 3.4 * u) }
                    }
                }
                if !content.isInstagram, !content.handle.isEmpty { line(content.user, face, 3.1 * u).foregroundStyle(muted) }
            }
        }
    }

    /// Only the words, big, and the author at the foot of the page.
    private var signedAtTheBottom: some View {
        VStack(alignment: .leading, spacing: 0) {
            words
            Spacer(minLength: 0)
            if foot > 0 {
                // From the design workshop: poster avatar=beside size=7 gap=2.2 shape=circle tone=color author=handle
                HStack(spacing: 2.2 * u) {
                    if let signed { round(signed, foot) }
                    HStack(spacing: 0) {
                        line(content.user, style.signatureFace(look.font), style.signatureSize * u).foregroundStyle(style == .mono ? muted : textColor)
                        if let badge = content.badge { BadgeMark(badge: badge, letters: style.signatureSize * u) }
                    }
                }
                .frame(height: foot)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Parts

    /// The words at the size they come out, and the photo that goes with them.
    private func fitted() -> (words: FittedWords?, photo: CGSize) {
        guard !content.text.isEmpty else { return (nil, photoSize(maxHeight: space)) }
        let fitter = WordFitter(text: content.text, face: face, width: column, u: u)
        let tallest = isPhotoFirst ? PhotoFirst(fitter: fitter, space: space).photoHeight(ratio: photoRatio) : space * 0.6
        let photo = photoSize(maxHeight: tallest)
        let room = photo.height > 0 ? space - photo.height - photoGap : space
        let biggest = max(WordFitter.smallest, style.maxSize * (isPhotoFirst ? PhotoFirst.letters : 1) * look.size.scale)
        let words = fitter.fit(height: min(room, space * 0.62), room: room, max: biggest * u)
        return (words, photo)
    }

    @ViewBuilder private var words: some View {
        let (words, photo) = fitted()
        VStack(alignment: .leading, spacing: photoGap) {
            if isPhotoFirst { picture(photo) }
            if let words {
                VStack(alignment: .leading, spacing: face.leading * words.size) {
                    ForEach(Array(words.lines.enumerated()), id: \.offset) { _, text in
                        line(Ink.paint(text, look.ink, dark: dark), face, words.size).fixedSize(horizontal: true, vertical: false)
                    }
                }
            }
            if !isPhotoFirst { picture(photo) }
        }
    }

    @ViewBuilder private func picture(_ size: CGSize) -> some View {
        if let photo = content.photo {
            Image(decorative: photo, scale: 1).resizable().interpolation(.high)
                .frame(width: size.width, height: size.height)
                .clipShape(.rect(cornerRadius: photoRadius, style: .continuous))
        }
    }

    /// Who wrote it, in a circle.
    private func round(_ picture: CGImage, _ size: CGFloat) -> some View {
        Image(decorative: picture, scale: 1).resizable().interpolation(.high).scaledToFill()
            .frame(width: size, height: size)
            .clipShape(.circle)
    }

    /// Never cropped: full width, or narrower if it's too tall.
    private func photoSize(maxHeight: CGFloat) -> CGSize {
        guard content.photo != nil else { return .zero }
        let height = min(column * photoRatio, maxHeight)
        return CGSize(width: height / photoRatio, height: height)
    }

    private var photoRatio: CGFloat { content.photo.map { CGFloat($0.height) / CGFloat($0.width) } ?? 1 }

    /// One line, as tall as its capital letters, cut with "…" if too long.
    private func line(_ text: String, _ face: Typeface, _ size: CGFloat) -> some View {
        line(AttributedString(text), face, size)
    }

    private func line(_ text: AttributedString, _ face: Typeface, _ size: CGFloat) -> some View { OneLine(text: text, face: face, size: size) }
}

/// One line, as tall as its capital letters. In the images and in the widget.
struct OneLine: View {
    let text: AttributedString
    let face: Typeface
    let size: CGFloat

    var body: some View {
        let cap = FittedWords.capHeight * size
        Text(text)
            .font(Font(face.font(size)))
            .tracking(face.tracking * size)
            .lineLimit(1)
            .alignmentGuide(.top) { $0[.firstTextBaseline] - cap }
            .frame(height: cap, alignment: .top)
    }
}

/// The badge of a verified account, after its name or its user. In the images and in
/// the widget. From the design workshop: badge scope=all size=1.2 gap=0.25
struct BadgeMark: View {
    let badge: Badge
    /// The size of the letters before it.
    let letters: CGFloat

    var body: some View {
        if let picture = badge.picture {
            Image(decorative: picture, scale: 1).resizable().interpolation(.high)
                .frame(width: 1.2 * letters, height: 1.2 * letters)
                // No taller than the capital letters for the line, so nothing moves.
                .frame(height: FittedWords.capHeight * letters)
                .padding(.leading, 0.25 * letters)
        }
    }
}

/// The image at any size on screen.
struct PostImage: View {
    let canvas: PostCanvas
    let width: CGFloat
    /// Where the three styles are side by side, VoiceOver says which one it is.
    var saysStyle = false

    var body: some View {
        canvas.scaled(to: width)
            .says(canvas.content, style: saysStyle ? canvas.style : nil)
    }
}

extension PostCanvas {
    func scaled(to width: CGFloat) -> some View {
        scaleEffect(width / Self.width, anchor: .topLeading)
            .frame(width: width, height: width * format.ratio, alignment: .topLeading)
    }
}

extension View {
    /// What VoiceOver reads of a post, however it's drawn.
    func says(_ content: PostContent, style: PostStyle? = nil) -> some View {
        let author = content.name.isEmpty ? content.handle : content.name
        let photo = content.photo != nil && !content.text.isEmpty ? String(localized: "With a photo") : ""
        let badge = content.badge != nil ? String(localized: "Verified account") : ""
        return accessibilityElement()
            .accessibilityLabel(Text(verbatim: content.text.isEmpty ? String(localized: "Photo") : content.text))
            .accessibilityValue(Text(verbatim: [author, badge, photo, style?.name ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")))
    }
}

extension PostStyle {
    var name: String {
        switch self {
        case .classic: String(localized: "Classic")
        case .poster: String(localized: "Poster")
        case .mono: String(localized: "Mono")
        }
    }
}
