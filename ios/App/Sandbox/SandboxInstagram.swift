#if APP_SANDBOX
import UIKit

/// The invented screens of Instagram: a post with its photo from edge to edge, and what
/// goes around it, measured on real ones. Its words come cut after a line, as Instagram
/// leaves them, or whole. No real person or post, and none of Instagram's own marks: the
/// symbols are Apple's. The robot knows them by the same names (`Pretend.swift`).
nonisolated struct SandboxInstagram: Sendable {
    /// What it says around the words, in the language of the iPhone.
    struct Language: Sendable {
        let more: String, ago: String, liked: String
        static let spanish = Language(more: "más", ago: "Hace 4 horas", liked: "Les gusta a ejemplo8 y otras personas")
        /// The eight of the app.
        static let all: [(id: String, language: Language)] = [
            ("es", spanish),
            ("en", .init(more: "more", ago: "4 hours ago", liked: "Liked by ejemplo8 and others")),
            ("de", .init(more: "mehr", ago: "Vor 4 Stunden", liked: "Gefällt ejemplo8 und weiteren Personen")),
            ("fr", .init(more: "plus", ago: "Il y a 4 heures", liked: "Aimé par ejemplo8 et d’autres personnes")),
            ("it", .init(more: "altro", ago: "4 ore fa", liked: "Piace a ejemplo8 e altri")),
            ("ja", .init(more: "続きを読む", ago: "4時間前", liked: "ejemplo8、他が「いいね！」しました")),
            ("pt-BR", .init(more: "mais", ago: "Há 4 horas", liked: "Curtido por ejemplo8 e outras pessoas")),
            ("zh-Hans", .init(more: "更多", ago: "4小时前", liked: "ejemplo8和其他用户赞了")),
        ]
    }

    /// All its words, if they're open.
    var words = ""
    /// Only its first line, and «… more» after it.
    var opening: String?
    /// Where the row of who wrote it starts. Under 0, the page has been moved up.
    var top: CGFloat = 104
    /// Of the photo, by its width.
    var ratio: CGFloat = 1
    /// The place, under the user.
    var place = "Plaza del pueblo"
    var language = Language.spanish

    /// Colors by their own names: X has others.
    struct Ink { let page, words, dim: UIColor }
}

nonisolated extension SandboxCapture {
    private static let fair = Author(name: "", handle: "ejemplo_fotos_", hue: 0.55)
    private static let baker = Author(name: "", handle: "ejemplo.pan", hue: 0.1)
    private static let light = Author(name: "", handle: "ejemplo7", hue: 0.8)
    private static let night = Author(name: "", handle: "ejemplo_noche", hue: 0.68)

    private static let fairWords = """
        La feria del barrio cumple cuarenta años y sigue oliendo igual.

        El primer año hubo tres puestos y una rifa. Este año hay veinte, y la rifa la sigue llevando Carmen.

        Venid el sábado, desde las once. #feria con @ejemplo8
        """
    private static let lightWords = "Subir los 217 escalones del faro tiene premio.\nDesde arriba se ve el pueblo entero, y los días claros la isla."
    private static let nightWords = "Anoche se fue la luz en toda la calle.\nSacamos las sillas y nadie quiso que volviera."

    /// In the order of Photos, newest first: the words of each one were captured after its photo.
    static let instagram: [(id: String, capture: SandboxCapture)] = [
        ("ig-pie", post(.init(words: fairWords, top: -330), by: fair, 0.15)),
        ("ig-foto", post(.init(opening: "La feria del barrio cumple cua…", top: 104), by: fair, 0.15)),
        ("ig-corta", post(.init(words: "Pan de martes, recién hecho."), by: baker, 0.35)),
        // So tall that its words are under the bar at the foot.
        ("ig-faro-pie", post(.init(words: lightWords, top: -520, ratio: 4 / 3), by: light, 0.6)),
        ("ig-faro", post(.init(opening: "Subir los 217 escalones del f…", top: 150, ratio: 4 / 3), by: light, 0.6)),
        // Several photos, and opened with the photo still on screen.
        ("ig-noche-pie", post(.init(words: nightWords, top: 96, ratio: 1.1), by: night, 0.7, 0.9, isDark: true)),
        ("ig-noche", post(.init(opening: "Anoche se fue la luz en toda…", top: 96, ratio: 1.1), by: night, 0.7, 0.9, isDark: true)),
    ]

    private static func post(_ page: SandboxInstagram, by author: Author, _ photos: CGFloat..., isDark: Bool = false) -> SandboxCapture {
        SandboxCapture(kind: .instagram, author: author, text: page.words, photos: photos, isDark: isDark, instagram: page)
    }

    /// The same one with Instagram in another language, or with other words.
    func inLanguage(_ language: SandboxInstagram.Language, saying words: String? = nil) -> SandboxCapture {
        var other = self
        other.instagram?.language = language
        if let words {
            other.text = words
            other.instagram?.words = words
        }
        return other
    }

    // MARK: - Drawing

    private var colors: SandboxInstagram.Ink {
        isDark ? .init(page: UIColor(red: 11 / 255, green: 16 / 255, blue: 20 / 255, alpha: 1), words: UIColor(white: 0.97, alpha: 1), dim: UIColor(red: 0.62, green: 0.65, blue: 0.68, alpha: 1))
            : .init(page: .white, words: UIColor(red: 12 / 255, green: 16 / 255, blue: 20 / 255, alpha: 1), dim: UIColor(red: 0.42, green: 0.45, blue: 0.48, alpha: 1))
    }

    func drawInstagram() {
        guard let page = instagram else { return }
        let ink = colors
        ink.page.setFill()
        UIRectFill(CGRect(x: 0, y: 0, width: 402, height: 874))
        // The end of the post before.
        if page.top > 90 { line("Hace 2 días", 12, page.top - 26, 12, color: ink.dim) }
        let end = draw(page, author, photos, from: page.top)
        // The next one, half under the bar.
        header(.init(name: "", handle: "ejemplo9", hue: 0.9), "Parque del Norte", at: end + 22)
        Self.landscape(0.45, in: CGRect(x: 0, y: end + 76, width: 402, height: 402))
        line("18:42", 40, 22, 17, .semibold, color: ink.words)
        bar()
    }

    /// Gives back where it ends.
    private func draw(_ page: SandboxInstagram, _ author: Author, _ photos: [CGFloat], from top: CGFloat) -> CGFloat {
        let ink = colors, photo = CGRect(x: 0, y: top + 54, width: 402, height: (402 * page.ratio).rounded())
        header(author, page.place, at: top)
        Self.landscape(photos[0], in: photo)
        var middle = photo.maxY + 24
        if photos.count > 1 {
            for i in photos.indices {
                (i == 0 ? UIColor.systemBlue : ink.dim.withAlphaComponent(0.4)).setFill()
                UIBezierPath(ovalIn: CGRect(x: 201 - CGFloat(photos.count) * 5 + CGFloat(i) * 10, y: photo.maxY + 12, width: 6, height: 6)).fill()
            }
            middle = photo.maxY + 42
        }
        // The heart is 23 points wide on a real one, and the bookmark 18: the app looks for them.
        for (symbol, x, width) in [("heart", 24.0, 28.5), ("bubble", 92, 25), ("arrow.2.squarepath", 156, 25), ("paperplane", 214, 24)] { draw(symbol, x, middle, width: width) }
        draw("bookmark", 378, middle, width: 27, tall: 0.73)
        for (count, x) in [("225", 41.0), ("9", 109), ("4", 173), ("10", 231)] { line(count, x, middle - 8.5, 14, .semibold, color: ink.words) }

        Self.face(.init(name: "", handle: "", hue: 0.2), in: CGRect(x: 12, y: middle + 25, width: 18, height: 18))
        line(page.language.liked, 36, middle + 26, 13.5, color: ink.words)
        let text = NSMutableAttributedString(string: author.handle + " ", attributes: [.font: UIFont.systemFont(ofSize: 14, weight: .semibold), .foregroundColor: ink.words])
        let plain: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 14), .foregroundColor: ink.words]
        text.append(NSAttributedString(string: page.opening ?? page.words, attributes: plain))
        if page.opening != nil { text.append(NSAttributedString(string: " " + page.language.more, attributes: [.font: UIFont.systemFont(ofSize: 14), .foregroundColor: ink.dim])) }
        let rows = NSMutableParagraphStyle()
        (rows.minimumLineHeight, rows.maximumLineHeight) = (18, 18)
        text.addAttribute(.paragraphStyle, value: rows, range: NSRange(location: 0, length: text.length))
        let room = CGSize(width: 378, height: 900), size = text.boundingRect(with: room, options: .usesLineFragmentOrigin, context: nil)
        text.draw(with: CGRect(origin: CGPoint(x: 12, y: middle + 47), size: room), options: .usesLineFragmentOrigin, context: nil)
        let end = middle + 47 + size.height
        line(page.language.ago, 12, end + 5, 12, color: ink.dim)
        return end + 21
    }

    /// Who wrote it, with a ring around their picture, the place, and the menu at the right.
    private func header(_ author: Author, _ place: String, at top: CGFloat) {
        let ink = colors, face = CGRect(x: 10.7, y: top + 11, width: 32, height: 32)
        UIColor(hue: 0.92, saturation: 0.8, brightness: 0.95, alpha: 1).setStroke()
        let ring = UIBezierPath(ovalIn: face.insetBy(dx: -3, dy: -3))
        ring.lineWidth = 2
        ring.stroke()
        Self.face(author, in: face)
        line(author.handle, 52, top + 10, 14, .semibold, color: ink.words)
        line(place, 52, top + 28, 12, color: ink.words)
        ink.words.setFill()
        UIBezierPath(roundedRect: CGRect(x: 370, y: top + 22, width: 20, height: 2), cornerRadius: 1).fill()
        UIBezierPath(roundedRect: CGRect(x: 370, y: top + 29.5, width: 14, height: 2), cornerRadius: 1).fill()
    }

    /// The bar at the foot floats over the page.
    private func bar() {
        let place = CGRect(x: 52, y: 798, width: 298, height: 52), context = UIGraphicsGetCurrentContext()!
        context.saveGState()
        context.setShadow(offset: .zero, blur: 12, color: UIColor(white: 0, alpha: 0.18).cgColor)
        (isDark ? UIColor(red: 0.1, green: 0.12, blue: 0.14, alpha: 1) : .white).setFill()
        UIBezierPath(roundedRect: place, cornerRadius: 26).fill()
        context.restoreGState()
        for (i, symbol) in ["house.fill", "play.square", "paperplane", "magnifyingglass", "person.crop.circle"].enumerated() { draw(symbol, 87 + CGFloat(i) * 57, 824, width: 20) }
    }

    /// One of Apple's symbols, by its middle. They have some air around them.
    private func draw(_ symbol: String, _ x: CGFloat, _ y: CGFloat, width: CGFloat, tall: CGFloat = 1) {
        guard let picture = UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 40, weight: .regular))?.withTintColor(colors.words, renderingMode: .alwaysOriginal) else { return }
        let height = width * picture.size.height / picture.size.width * tall
        picture.draw(in: CGRect(x: x - width / 2, y: y - height / 2, width: width, height: height))
    }

    private func line(_ words: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ weight: UIFont.Weight = .regular, color: UIColor) {
        (words as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color])
    }
}
#endif
