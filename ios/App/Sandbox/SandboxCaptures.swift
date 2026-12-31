#if APP_SANDBOX
import UIKit

/// The invented screenshots, drawn on the spot: posts with everything that's
/// around them in the real app, and screens that aren't a post. No real person
/// or post in any of them; the badges are X's own, as in a real one. The robot
/// knows them by the same names (`Pretend.swift`).
nonisolated struct SandboxCapture: Sendable {
    enum Kind: Sendable { case page, timeline, instagram, chat, notes, settings, map, camera }

    struct Author: Sendable, Equatable {
        let name: String, handle: String
        /// From 0 to 1, for the color of the picture.
        let hue: CGFloat
        /// A real picture instead, by its file in `SandboxStart.storePhotos`.
        var picture: String?
        static let first = Author(name: "Nombre de ejemplo", handle: "ejemplo1", hue: 0.08)
        static let second = Author(name: "Otra persona", handle: "ejemplo2", hue: 0.5)
        static let third = Author(name: "Ángela Muñoz", handle: "ejemplo3", hue: 0.75)
        static let camera = Author(name: "Alguien con cámara", handle: "ejemplo4", hue: 0.3)
        static let abroad = Author(name: "Alguien de fuera", handle: "_ejemplo_5", hue: 0.62)
        static let low = Author(name: "かる", handle: "ejemplo_tabun", hue: 0.9)
        static let all = [first, second, third, camera]
    }

    struct Quote: Sendable { let author: Author, text: String }

    var kind = Kind.page
    var author = Author.first
    var text = ""
    /// One number for each photo, from 0 to 1: each one draws a different photo.
    var photos: [CGFloat] = []
    var isDark = false
    var badge: Badge?
    /// In another language: «Mostrar traducción» goes over the words, as X does since 2026.
    var isForeign = false
    /// The photo goes on below the screen, down to the box to answer. The date can't be seen.
    var isTall = false
    var quote: Quote?
    /// A real photo, by its file in `SandboxStart.storePhotos`. Only for the App Store.
    var picture: String?
    /// What a post of Instagram has of its own (`SandboxInstagram.swift`).
    var instagram: SandboxInstagram?
    /// What X writes around it, in the language of the iPhone.
    var title = "Post", date = "18:42 · 23 dic 2026 · 48 mil visualizaciones"

    /// The rest of what surrounds a post, for the App Store's before and after.
    struct Around: Sendable {
        let follow: String, answer: String
        let replies: [(author: Author, text: String)]
    }
    var around: Around?
    /// Only what the app keeps, each thing in its place: the other half of that picture.
    var isClean = false

    // MARK: - The ones the list asks for

    static let named: [(id: String, capture: SandboxCapture)] = [
        ("corto", .init(text: "Perder el tren y que no importe.")),
        ("largo", .init(author: .second, text: """
            Tres cosas que aprendí ordenando la mesa:

            1. El cajón de los cables no se ordena, se acepta.
            2. Todo bolígrafo perdido vuelve en primavera.
            3. Lo que guardas por si acaso nunca es el caso.

            Mi abuela lo decía mejor, pero ella no tenía cables. Tenía botones, y los tenía en una lata de galletas que nunca tuvo galletas.

            Guardad los botones.
            """)),
        ("foto", .init(author: .second, text: "Las seis y media, desde la cocina", photos: [0.05])),
        ("varias", .init(author: .third, text: "Cuatro esquinas del mismo barrio", photos: [0.1, 0.35, 0.6, 0.85])),
        ("solofoto-a", .init(author: .camera, photos: [0.12])),
        ("solofoto-b", .init(author: .camera, photos: [0.62])),
        ("emojis", .init(text: "Hoy pan de pueblo 🥖 y café ☕ en la plaza")),
        ("horas", .init(author: .second, text: "Mañana en la plaza:\n• 10:00 Apertura\n• 11:30 Taller de pan\n• 18:00 Concierto\nEntrada libre.")),
        ("citado", .init(author: .third, text: "Esto es justo lo que decía mi abuela.", quote: Quote(author: .second, text: "El pan del martes sabe mejor que el del lunes."))),
        ("verificada", .init(author: .third, text: "Volver andando a casa y llegar antes.", badge: .blue)),
        ("oscuro", .init(text: "De noche el barrio se oye mejor.", isDark: true, badge: .government)),
        ("timeline", .init(kind: .timeline, author: .second, text: "El pan está mejor los martes y nadie en el pueblo sabe decirte por qué.", badge: .business)),
        ("aleman", .init(text: "Dienstags schmeckt das Brot besser und niemand im Dorf weiß, warum das so ist.")),
        ("japones", .init(author: .second, text: "火曜日のパンはいつもよりおいしいのに、その理由を知っている人は村に一人もいません。")),
        ("colores", .init(author: .third, text: "Mi abuela decía «¿has comido?» y ya estaba todo dicho. #SantCugat con @ejemplo1")),
        ("traducir", .init(author: .abroad, text: "The bread is better on Tuesdays and nobody here can tell you why.", isForeign: true)),
        ("alta", .init(author: .second, text: "Desde el faro, justo antes de la lluvia.", photos: [0.28], isTall: true)),
    ]

    /// Not among the photos unless it's asked for as the last one: `SANDBOX_LAST=cita`.
    static let extra: [(id: String, capture: SandboxCapture)] = [
        ("cita", .init(author: .third, text: "“A veces lo que más miedo da es que salga bien, porque entonces ya no queda excusa.”\n\n— Mi abuela")),
        ("guion", .init(author: .low, text: "火曜日のパンはいつもよりおいしい気がする。たぶん。")),
        ("mencion", .init(author: .first, text: "Hoy ha venido @ejemplo8 a por pan y se ha llevado tres barras.")),
    ]

    static let others: [(id: String, capture: SandboxCapture)] = [
        ("chat", .init(kind: .chat)), ("nota", .init(kind: .notes)), ("ajustes", .init(kind: .settings)), ("mapa", .init(kind: .map)),
    ]

    /// Short posts, all different, for a full wall.
    static func filler(_ number: Int) -> SandboxCapture {
        let who = ["Mi vecina", "El panadero", "Mi abuela", "La del tercero", "El cartero", "Un señor con sombrero", "La bibliotecaria", "Mi primo", "El del bar", "Una niña"]
        let what = [
            "dice que mañana llueve.", "ha vuelto a perder las llaves.", "riega las plantas de noche.", "saluda a todos los perros.", "nunca coge el ascensor.",
            "guarda los tapones de corcho.", "canta cuando cree que está sola.", "sabe a qué hora pasa el tren.", "tiene una silla en la acera.", "cuenta los escalones.",
            "lleva siempre dos bolígrafos.", "le habla a la radio.", "deja la puerta abierta.", "pinta las persianas de verde.", "desayuna dos veces.",
        ]
        let days = ["", "Los lunes, ", "En agosto, ", "Desde el martes, "]
        let subject = who[number % who.count], day = days[(number / (who.count * what.count)) % days.count]
        let text = day + (day.isEmpty ? subject : subject.prefix(1).lowercased() + subject.dropFirst()) + " " + what[(number / who.count) % what.count]
        return .init(author: Author.all[number % Author.all.count], text: text, photos: number % 5 == 4 ? [CGFloat(number % 17) / 17] : [])
    }

    // MARK: - Drawing

    /// A picture as Photos gives it: the bytes of a file.
    func file() -> Data { kind == .camera ? image().jpegData(compressionQuality: 0.8)! : image().pngData()! }

    /// In points. Three pixels each, like an iPhone's screen.
    private var size: CGSize { kind == .camera ? CGSize(width: 1344, height: 1008) : CGSize(width: 402, height: 874) }

    func image() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        (format.scale, format.opaque, format.preferredRange) = (3, true, .standard)
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            (isDark ? UIColor.black : .white).setFill()
            UIRectFill(CGRect(origin: .zero, size: size))
            switch kind {
            case .page: drawPage()
            case .timeline: drawTimeline()
            case .instagram: drawInstagram()
            case .chat: drawChat()
            case .notes:
                write("Lista", 20, 90, 30, .bold)
                write("pan\naceite\nescribir a Marta\ncambiar la bombilla", 20, 140, 18)
            case .settings:
                write("Ajustes", 20, 80, 32, .bold)
                for (i, row) in ["Modo avión", "Wi-Fi", "Bluetooth", "Batería", "Notificaciones", "Pantalla y brillo"].enumerated() { write(row, 60, 150 + CGFloat(i) * 48, 17) }
            case .map:
                fill(CGRect(x: 0, y: 0, width: 402, height: 560), UIColor(hue: 0.35, saturation: 0.3, brightness: 0.85, alpha: 1), radius: 0)
                write("Estación de tren", 20, 590, 24, .bold)
                write("12 min andando", 20, 624, 17, color: dim)
            case .camera: Self.landscape(0.4, in: CGRect(origin: .zero, size: size))
            }
        }
    }

    private var ink: UIColor { isDark ? Self.rgb(231, 233, 234) : Self.rgb(15, 20, 25) }
    private var dim: UIColor { isDark ? Self.rgb(113, 118, 123) : Self.rgb(83, 100, 113) }
    private static let blue = rgb(29, 155, 240)
    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor { UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: 1) }

    private func drawPage() {
        if !isClean {
            write("18:42", 40, 22, 17, .semibold)
            write(title, 183, 60, 17, .bold)
        }
        Self.face(author, in: CGRect(x: 16, y: 96, width: 40, height: 40))
        let end = write(author.name, 64, 97, 16, .bold)
        drawBadge(at: end.x + 3, 98.5)
        write("@" + author.handle, 64, 117, 15, color: dim)
        var y: CGFloat = 150
        if isForeign {
            dim.setStroke()
            UIBezierPath(ovalIn: CGRect(x: 18, y: 146, width: 11, height: 11)).stroke()
            // In the color each person chooses in X.
            write("Mostrar traducción", 36, 143, 14, color: Self.rgb(249, 24, 128))
            y = 166
        }
        if !text.isEmpty { y = write(text, 16, y, 17).y + 12 }
        if isTall { return drawTallPhoto(from: y) }
        if !photos.isEmpty { y = drawPhotos(at: y) + 12 }
        if let picture = Self.stored(picture) { y = draw(picture, at: y) + 12 }
        if let quote { y = draw(quote, at: y) + 12 }
        if isClean { return }
        if let around { return draw(around, at: y) }
        write(date, 16, y + 2, 15, color: dim)
        for (i, count) in ["312", "1.204", "9.871", "540"].enumerated() { write(count, 16 + CGFloat(i) * 110, y + 48, 14, color: dim) }
        // Someone's answer, that must not come in.
        guard y < 640 else { return }
        drawInLine(.init(name: "Quien contesta", handle: "ejemplo9", hue: 0.9), "Yo ni lo intento, la verdad.", at: y + 100)
    }

    /// Counts under a thousand: from there on, each language writes them its own way.
    /// The button to follow, the counts with their symbols (Apple's), the answers and the box for one more.
    private func draw(_ around: Around, at y: CGFloat) {
        let label = around.follow as NSString, font: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 15, weight: .bold)]
        let width = label.size(withAttributes: font).width + 32
        fill(CGRect(x: 386 - width, y: 99, width: width, height: 34), ink, radius: 17)
        write(around.follow, 386 - width + 16, 107, 15, .bold, color: isDark ? .black : .white)
        write(date, 16, y + 2, 15, color: dim)
        for (i, one) in [("bubble.left", "312"), ("arrow.2.squarepath", "86"), ("heart", "940"), ("bookmark", "540")].enumerated() {
            let x = 16 + CGFloat(i) * 98
            UIImage(systemName: one.0, withConfiguration: UIImage.SymbolConfiguration(pointSize: 16))?.withTintColor(dim, renderingMode: .alwaysOriginal).draw(at: CGPoint(x: x, y: y + 42))
            write(one.1, x + 27, y + 44, 14, color: dim)
        }
        var next = y + 88
        for reply in around.replies where next < 705 { next = drawInLine(reply.author, reply.text, at: next, counts: ["2", "8", "46", "310"]) + 12 }
        (isDark ? UIColor.black : .white).setFill()
        UIRectFill(CGRect(x: 0, y: 770, width: 402, height: 104))
        fill(CGRect(x: 16, y: 782, width: 370, height: 38), isDark ? Self.rgb(32, 35, 39) : Self.rgb(239, 243, 244), radius: 19)
        write(around.answer, 32, 792, 15, color: dim)
    }

    private func drawTimeline() {
        write("18:42", 40, 22, 17, .semibold)
        let y = drawInLine(author, text, at: 90, badge: badge)
        drawInLine(.init(name: "Quien viene después", handle: "ejemplo9", hue: 0.9), "Esto es de otro post.", at: y + 24)
    }

    /// As in the timeline: name, handle and time in one line.
    @discardableResult
    private func drawInLine(_ author: Author, _ words: String, at y: CGFloat, badge: Badge? = nil, counts: [String] = ["12", "34", "560", "7,8 mil"]) -> CGFloat {
        Self.face(author, in: CGRect(x: 16, y: y, width: 40, height: 40))
        var end = write(author.name, 64, y + 1, 16, .bold).x
        if badge != nil {
            drawBadge(at: end + 3, y + 2.5)
            end += 19
        }
        write("@\(author.handle) · 2 h", end + 4, y + 1, 16, color: dim)
        let bottom = write(words, 64, y + 23, 17).y
        for (i, count) in counts.enumerated() { write(count, 84 + CGFloat(i) * 80, bottom + 12, 14, color: dim) }
        return bottom + 36
    }

    private func drawChat() {
        write("Marta", 170, 60, 17, .semibold)
        fill(CGRect(x: 16, y: 120, width: 260, height: 44), UIColor(white: 0.92, alpha: 1), radius: 14)
        write("¿Has visto lo de @ejemplo2?", 28, 132, 17)
        fill(CGRect(x: 150, y: 180, width: 236, height: 44), .systemBlue, radius: 14)
        write("Sí, me lo pasó @ejemplo1", 162, 192, 17, color: .white)
        write("Hoy 18:42", 170, 240, 12, color: dim)
    }

    /// Several come together, in a grid. Gives back where they end.
    private func drawPhotos(at y: CGFloat) -> CGFloat {
        let box = CGRect(x: 16, y: y, width: 370, height: photos.count == 1 ? 230 : 250)
        let context = UIGraphicsGetCurrentContext()!
        context.saveGState()
        UIBezierPath(roundedRect: box, cornerRadius: 16).addClip()
        if photos.count == 1 {
            Self.landscape(photos[0], in: box)
        } else {
            let gap: CGFloat = 2, half = CGSize(width: (box.width - gap) / 2, height: (box.height - gap) / 2)
            for (i, photo) in photos.prefix(4).enumerated() {
                let place = CGRect(x: box.minX + CGFloat(i % 2) * (half.width + gap), y: box.minY + CGFloat(i / 2) * (half.height + gap), width: half.width, height: half.height)
                context.saveGState()
                context.clip(to: place)
                Self.landscape(photo, in: place)
                context.restoreGState()
            }
        }
        context.restoreGState()
        return box.maxY
    }

    /// Down to the box to answer, with the buttons of the app under it.
    private func drawTallPhoto(from y: CGFloat) {
        Self.landscape(photos[0], in: CGRect(x: 16, y: y, width: 370, height: 734 - y))
        fill(CGRect(x: 16, y: 743, width: 370, height: 34), isDark ? Self.rgb(32, 35, 39) : Self.rgb(239, 243, 244), radius: 17)
        write("Postea tu respuesta", 30, 751, 14, color: dim)
        for x in stride(from: CGFloat(30), to: 380, by: 80) { fill(CGRect(x: x, y: 800, width: 20, height: 18), ink, radius: 5) }
    }

    /// Whole, as X shows one alone, unless it's too tall for the page. Gives back where it ends.
    private func draw(_ picture: UIImage, at y: CGFloat) -> CGFloat {
        let box = CGRect(x: 16, y: y, width: 370, height: min(370 * picture.size.height / picture.size.width, 480))
        let context = UIGraphicsGetCurrentContext()!
        context.saveGState()
        UIBezierPath(roundedRect: box, cornerRadius: 16).addClip()
        Self.fill(box, with: picture)
        context.restoreGState()
        return box.maxY
    }

    private static func fill(_ box: CGRect, with picture: UIImage) {
        let scale = max(box.width / picture.size.width, box.height / picture.size.height)
        let size = CGSize(width: picture.size.width * scale, height: picture.size.height * scale)
        picture.draw(in: CGRect(x: box.midX - size.width / 2, y: box.midY - size.height / 2, width: size.width, height: size.height))
    }

    /// Without it, the App Store screenshots would be wrong: better to stop.
    static func stored(_ name: String?) -> UIImage? {
        guard let name else { return nil }
        let file = SandboxStart.storePhotos.appending(path: name)
        guard let picture = UIImage(contentsOfFile: file.path) else { fatalError("[sandbox] «\(name)» isn't in \(SandboxStart.storePhotos.path)") }
        return picture
    }

    private func draw(_ quote: Quote, at y: CGFloat) -> CGFloat {
        Self.face(quote.author, in: CGRect(x: 28, y: y + 12, width: 20, height: 20))
        let end = write(quote.author.name, 54, y + 12, 15, .bold)
        write("@\(quote.author.handle) · 5 h", end.x + 4, y + 12, 15, color: dim)
        let bottom = write(quote.text, 28, y + 36, 15).y + 12
        dim.withAlphaComponent(0.4).setStroke()
        UIBezierPath(roundedRect: CGRect(x: 16.5, y: y + 0.5, width: 369, height: bottom - y), cornerRadius: 16).stroke()
        return bottom
    }

    /// The official one, as wide as on a real iPhone: 13 points, and its margin.
    private func drawBadge(at x: CGFloat, _ y: CGFloat) {
        guard let picture = badge?.picture else { return }
        UIImage(cgImage: picture).draw(in: CGRect(x: x, y: y, width: 15.5, height: 15.5))
    }

    /// Wrapped at the right margin, mentions and hashtags in blue. Gives back where it ends.
    @discardableResult
    private func write(_ words: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ weight: UIFont.Weight = .regular, color: UIColor? = nil) -> CGPoint {
        let text = NSMutableAttributedString(string: words, attributes: [.font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color ?? ink])
        if color == nil {
            for word in words.matches(of: #/[@#]\w+/#) { text.addAttribute(.foregroundColor, value: Self.blue, range: NSRange(word.range, in: words)) }
        }
        let room = CGRect(x: x, y: y, width: 386 - x, height: 900)
        let box = text.boundingRect(with: room.size, options: .usesLineFragmentOrigin, context: nil)
        text.draw(with: room, options: .usesLineFragmentOrigin, context: nil)
        return CGPoint(x: x + box.width, y: y + box.height)
    }

    private func fill(_ box: CGRect, _ color: UIColor, radius: CGFloat) {
        color.setFill()
        UIBezierPath(roundedRect: box, cornerRadius: radius).fill()
    }

    /// Someone's round picture.
    static func face(_ author: Author, in box: CGRect) {
        if let picture = stored(author.picture) {
            let context = UIGraphicsGetCurrentContext()!
            context.saveGState()
            UIBezierPath(ovalIn: box).addClip()
            fill(box, with: picture)
            return context.restoreGState()
        }
        UIColor(hue: author.hue, saturation: 0.6, brightness: 0.5, alpha: 1).setFill()
        UIBezierPath(ovalIn: box).fill()
        UIColor(hue: author.hue, saturation: 0.2, brightness: 0.95, alpha: 1).setFill()
        UIBezierPath(ovalIn: box.insetBy(dx: box.width * 0.32, dy: box.height * 0.32)).fill()
    }

    /// A sky, a sun and a hill: never the same with another number.
    static func landscape(_ seed: CGFloat, in box: CGRect) {
        let context = UIGraphicsGetCurrentContext()!
        context.saveGState()
        context.clip(to: box)
        let sky = [UIColor(hue: seed, saturation: 0.55, brightness: 0.45, alpha: 1).cgColor, UIColor(hue: (seed + 0.12).truncatingRemainder(dividingBy: 1), saturation: 0.45, brightness: 0.9, alpha: 1).cgColor]
        let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: sky as CFArray, locations: [0, 1])!
        context.drawLinearGradient(gradient, start: CGPoint(x: box.midX, y: box.minY), end: CGPoint(x: box.midX, y: box.maxY), options: [])
        UIColor(white: 1, alpha: 0.9).setFill()
        let sun = box.height * 0.22
        UIBezierPath(ovalIn: CGRect(x: box.minX + box.width * (0.15 + 0.6 * seed), y: box.minY + box.height * 0.18, width: sun, height: sun)).fill()
        UIColor(hue: seed, saturation: 0.7, brightness: 0.25, alpha: 1).setFill()
        let hill = UIBezierPath()
        hill.move(to: CGPoint(x: box.minX, y: box.maxY))
        hill.addLine(to: CGPoint(x: box.minX, y: box.minY + box.height * (0.6 + 0.2 * seed)))
        hill.addQuadCurve(to: CGPoint(x: box.maxX, y: box.minY + box.height * (0.85 - 0.2 * seed)), controlPoint: CGPoint(x: box.midX, y: box.minY + box.height * 0.45))
        hill.addLine(to: CGPoint(x: box.maxX, y: box.maxY))
        hill.close()
        hill.fill()
        context.restoreGState()
    }

    // MARK: - As a saved post

    /// What the app would have read in it, for a wall that starts full.
    var reading: Reading {
        func picture(_ size: CGSize, _ draw: (CGRect) -> Void) -> CGImage? {
            let format = UIGraphicsImageRendererFormat()
            (format.scale, format.opaque) = (1, true)
            return UIGraphicsImageRenderer(size: size, format: format).image { _ in
                UIColor.white.setFill()
                UIRectFill(CGRect(origin: .zero, size: size))
                draw(CGRect(origin: .zero, size: size))
            }.cgImage
        }
        var reading = Reading(text: text, name: author.name, handle: author.handle, badge: badge)
        reading.avatar = picture(CGSize(width: 120, height: 120)) { Self.face(author, in: $0) }
        if let photo = photos.first { reading.photo = picture(CGSize(width: 1080, height: instagram.map { 1080 * $0.ratio } ?? 670)) { Self.landscape(photo, in: $0) } }
        if let instagram { (reading.isInstagram, reading.opening) = (true, instagram.opening ?? "") }
        if let photo = Self.stored(self.picture) { reading.photo = photo.cgImage }
        return reading
    }
}
#endif
