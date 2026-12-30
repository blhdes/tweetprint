import SwiftUI

/// One post as a strip of the page to print: as wide as the paper, and only as tall as what
/// it says, so a few straight cuts across separate them. In points, like the page itself.
/// From the design workshop: strips height=fit author=top photo=side share=0.34 size=14.5
/// margin=15 air=9
struct StripCanvas: View {
    static let page = PageFormat.print.size
    static let mm: CGFloat = 72 / 25.4
    private static let column = page.width - 30 * mm, air = 9 * mm
    private static let face = 10 * mm, authorGap = 4 * mm, photoGap = 7 * mm, letters: CGFloat = 10.5

    let content: PostContent
    let style: PostStyle
    let dark: Bool
    let look: Look

    private let words: FittedWords?
    private let photo: CGSize
    /// Of the whole strip.
    let height: CGFloat

    init(content: PostContent, style: PostStyle, dark: Bool, look: Look) {
        (self.content, self.style, self.dark, self.look) = (content, style, dark, look)
        photo = Self.photoSize(content.photo)
        let author = Self.authorHeight(content, style), above = author > 0 && !content.text.isEmpty ? author + Self.authorGap : author
        // As big as in the others, unless the whole post doesn't fit in a page.
        let room = Self.page.height - 2 * Self.air - above
        let fitter = WordFitter(text: content.text, face: style.stripFace(look.font), width: Self.wordsWidth(beside: photo), u: Self.page.width / 100, narrowest: 0.85)
        words = content.text.isEmpty ? nil : fitter.fit(height: room, room: room, max: style.stripSize)
        let written = words.map { (CGFloat($0.lines.count) * (FittedWords.capHeight + style.stripLeading) - style.stripLeading) * $0.size } ?? 0
        height = max(above + written, photo.height) + 2 * Self.air
    }

    var body: some View {
        HStack(alignment: .top, spacing: Self.photoGap) {
            VStack(alignment: .leading, spacing: Self.authorGap) {
                if Self.authorHeight(content, style) > 0 { author.frame(height: Self.authorHeight(content, style)) }
                if let words { lines(words) }
            }
            .frame(width: Self.wordsWidth(beside: photo), alignment: .leading)
            if let picture = content.photo {
                Image(decorative: picture, scale: 1).resizable().interpolation(.high)
                    .frame(width: photo.width, height: photo.height)
                    .clipShape(.rect(cornerRadius: 2 * Self.mm, style: .continuous))
            }
        }
        .foregroundStyle(ink)
        .frame(width: Self.column, height: height - 2 * Self.air, alignment: .topLeading)
        .frame(width: Self.page.width, height: height)
        .background(dark ? Color.black : .white)
    }

    private var ink: Color { dark ? .white : .black }
    private var muted: Color { Color(white: dark ? 0.62 : 0.4) }

    // MARK: Parts

    /// Classic has the name and the user, and the other two only the user. In Instagram
    /// there's only the user, as big as a name.
    private var author: some View {
        HStack(spacing: 3 * Self.mm) {
            if style != .mono, let avatar = content.avatar {
                Image(decorative: avatar, scale: 1).resizable().interpolation(.high).scaledToFill()
                    .frame(width: Self.face, height: Self.face)
                    .clipShape(.circle)
            }
            VStack(alignment: .leading, spacing: 0.52 * Self.letters) {
                if let title = Self.title(content, style) {
                    signed(title, Typeface(choice: style.face(look.font).choice, weight: .bold))
                }
                if Self.hasUser(content, style) {
                    signed(content.user, style.signatureFace(look.font), hasBadge: Self.title(content, style) == nil).foregroundStyle(muted)
                }
            }
        }
    }

    private func signed(_ text: String, _ face: Typeface, hasBadge: Bool = true) -> some View {
        HStack(spacing: 0) {
            OneLine(text: AttributedString(text), face: face, size: Self.letters)
            if hasBadge, let badge = content.badge { BadgeMark(badge: badge, letters: Self.letters) }
        }
    }

    private func lines(_ words: FittedWords) -> some View {
        let face = style.stripFace(look.font)
        return VStack(alignment: .leading, spacing: face.leading * words.size) {
            ForEach(Array(words.lines.enumerated()), id: \.offset) { _, text in
                OneLine(text: Ink.paint(text, look.ink, dark: dark), face: face, size: words.size).fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    // MARK: Sizes

    private static func title(_ content: PostContent, _ style: PostStyle) -> String? {
        let title = content.isInstagram ? content.user : content.name
        return style == .classic && !title.isEmpty ? title : nil
    }

    private static func hasUser(_ content: PostContent, _ style: PostStyle) -> Bool {
        !content.handle.isEmpty && !(style == .classic && content.isInstagram)
    }

    private static func authorHeight(_ content: PostContent, _ style: PostStyle) -> CGFloat {
        let count = CGFloat((title(content, style) == nil ? 0 : 1) + (hasUser(content, style) ? 1 : 0))
        guard count > 0 else { return 0 }
        let written = (count * (FittedWords.capHeight + 0.52) - 0.52) * letters
        return style != .mono && content.avatar != nil ? max(face, written) : written
    }

    private static func wordsWidth(beside photo: CGSize) -> CGFloat { photo.width > 0 ? column - photo.width - photoGap : column }

    /// Beside the words, and never cropped: narrower if it's very tall.
    private static func photoSize(_ photo: CGImage?) -> CGSize {
        guard let photo else { return .zero }
        let ratio = CGFloat(photo.height) / CGFloat(photo.width), height = min(column * 0.34 * ratio, 70 * mm)
        return CGSize(width: height / ratio, height: height)
    }
}

/// How each style writes in a strip: smaller and with more air than in an image.
private extension PostStyle {
    var stripSize: CGFloat { switch self { case .classic: 14.5; case .poster: 14.5 * 1.5; case .mono: 14.5 * 0.94 } }
    var stripLeading: CGFloat { switch self { case .classic: 0.62; case .poster: 0.42; case .mono: 0.72 } }

    func stripFace(_ font: FontChoice) -> Typeface {
        var face = face(font)
        face.leading = stripLeading
        return face
    }
}
