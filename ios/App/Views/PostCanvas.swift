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
    /// The font, and the color of hashtags and mentions.
    var look = Look()

    private var face: Typeface { style.face(look.font) }
    private var u: CGFloat { Self.width / 100 }
    private var ratio: CGFloat { shape ?? format.ratio }
    private var height: CGFloat { Self.width * ratio }
    private var column: CGFloat { Self.width - 2 * style.margin * u }
    /// Stories get more: Instagram covers the top and bottom with its buttons.
    private var marginY: CGFloat { ratio > 1.7 ? max(style.margin * u, 0.13 * height) : style.margin * u }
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
        let hasAuthor = !content.name.isEmpty || !content.handle.isEmpty
        let head = hasAuthor ? 15 * u : 0
        return VStack(alignment: .leading, spacing: 0) {
            if hasAuthor {
                author.frame(height: 9 * u)
                Color.clear.frame(height: 6 * u)
            }
            words(height: height - 2 * marginY - head)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var author: some View {
        HStack(spacing: 2.6 * u) {
            if let avatar = content.avatar {
                Image(decorative: avatar, scale: 1).resizable().interpolation(.high).scaledToFill()
                    .frame(width: 9 * u, height: 9 * u)
                    .clipShape(.circle)
            }
            VStack(alignment: .leading, spacing: 1.5 * u) {
                if !content.name.isEmpty { line(content.name, Typeface(choice: face.choice, weight: .bold), 3.4 * u) }
                if !content.handle.isEmpty { line("@" + content.handle, face, 3.1 * u).foregroundStyle(muted) }
            }
        }
    }

    /// Only the words, big, and the author at the foot of the page.
    private var signedAtTheBottom: some View {
        let foot = content.handle.isEmpty ? 0 : style.signatureSize * u
        return VStack(alignment: .leading, spacing: 0) {
            words(height: height - 2 * marginY - 8 * u - FittedWords.capHeight * foot)
            Spacer(minLength: 0)
            if foot > 0 {
                line("@" + content.handle, style.signatureFace(look.font), foot).foregroundStyle(style == .mono ? muted : textColor)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Parts

    @ViewBuilder private func words(height: CGFloat) -> some View {
        let gap = style.photoGap * u
        let photo = photoSize(maxHeight: height * (content.text.isEmpty ? 1 : 0.6))
        let room = photo.height > 0 ? height - photo.height - gap : height
        VStack(alignment: .leading, spacing: gap) {
            if !content.text.isEmpty {
                let fitted = WordFitter(text: content.text, face: face, width: column, u: u)
                    .fit(height: min(room, height * 0.62), room: room, max: style.maxSize * u)
                VStack(alignment: .leading, spacing: face.leading * fitted.size) {
                    ForEach(Array(fitted.lines.enumerated()), id: \.offset) { _, text in
                        line(Ink.paint(text, look.ink, dark: dark), face, fitted.size).fixedSize(horizontal: true, vertical: false)
                    }
                }
            }
            if let picture = content.photo {
                Image(decorative: picture, scale: 1).resizable().interpolation(.high)
                    .frame(width: photo.width, height: photo.height)
                    .clipShape(.rect(cornerRadius: style.photoRadius * u, style: .continuous))
            }
        }
    }

    /// Never cropped: full width, or narrower if it's too tall.
    private func photoSize(maxHeight: CGFloat) -> CGSize {
        guard let photo = content.photo else { return .zero }
        let ratio = CGFloat(photo.height) / CGFloat(photo.width)
        let height = min(column * ratio, maxHeight)
        return CGSize(width: height / ratio, height: height)
    }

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

/// The image at any size on screen.
struct PostImage: View {
    let canvas: PostCanvas
    let width: CGFloat
    /// Where the three styles are side by side, VoiceOver says which one it is.
    var saysStyle = false

    var body: some View {
        canvas
            .scaleEffect(width / PostCanvas.width, anchor: .topLeading)
            .frame(width: width, height: width * canvas.format.ratio, alignment: .topLeading)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: canvas.content.text.isEmpty ? String(localized: "Photo") : canvas.content.text))
            .accessibilityValue(Text(verbatim: details))
    }

    private var details: String {
        let content = canvas.content, author = content.name.isEmpty ? content.handle : content.name
        let photo = content.photo != nil && !content.text.isEmpty ? String(localized: "With a photo") : ""
        return [author, photo, saysStyle ? canvas.style.name : ""].filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

private extension PostStyle {
    var name: String {
        switch self {
        case .classic: String(localized: "Classic")
        case .poster: String(localized: "Poster")
        case .mono: String(localized: "Mono")
        }
    }
}
