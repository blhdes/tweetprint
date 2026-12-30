// Checks what is saved and what counts as repeated, with the app's own data.
import AppKit
import SwiftData

@main struct Check {
    static func main() throws {
        let place = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString)/posts.store")
        try FileManager.default.createDirectory(at: place.deletingLastPathComponent(), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: place.deletingLastPathComponent()) }
        let box = try Posts.open(ModelConfiguration(url: place)), store = box.mainContext
        var bad = 0
        func check(_ what: String, _ fine: Bool) { if !fine { bad += 1; print("MAL:", what) } }
        func all(_ handle: String) throws -> [Post] { try store.fetch(FetchDescriptor<Post>(predicate: #Predicate { $0.handle == handle })) }
        func reading(_ text: String, _ handle: String, _ photo: CGImage? = nil) -> Reading { var r = Reading(text: text, name: "Nombre", handle: handle); r.photo = photo; return r }

        /// A photo, or a page with words: two of these are the hardest to tell apart.
        func picture(_ seed: CGFloat, words: String? = nil, cut: CGFloat = 0, width: Int = 1000) -> CGImage {
            let height = width * 7 / 10, k = CGFloat(width) / 1000
            let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
            context.scaleBy(x: k, y: k); context.translateBy(x: -cut, y: cut)
            NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
            if let words {
                NSColor.white.setFill(); context.fill(CGRect(x: -50, y: -50, width: 1100, height: 800))
                NSAttributedString(string: words, attributes: [.font: NSFont.systemFont(ofSize: 60)]).draw(in: NSRect(x: 60, y: 60, width: 880, height: 580))
            } else {
                NSGradient(starting: NSColor(hue: seed, saturation: 0.6, brightness: 0.4, alpha: 1), ending: NSColor(hue: seed + 0.15, saturation: 0.5, brightness: 0.9, alpha: 1))!.draw(in: NSRect(x: -50, y: -50, width: 1100, height: 800), angle: 70)
                NSColor.white.setFill(); NSBezierPath(ovalIn: NSRect(x: 200 + seed * 400, y: 200, width: 220, height: 220)).fill()
            }
            return context.makeImage()!
        }

        _ = try store.keep(Post(reading("", "fotos", picture(0.1)))); _ = try store.keep(Post(reading("", "fotos", picture(0.6))))
        check("dos fotos distintas del mismo autor", try all("fotos").count == 2)
        _ = try store.keep(Post(reading("", "fotos", picture(0.1, cut: 4)))); _ = try store.keep(Post(reading("", "fotos", picture(0.1, width: 520))))
        check("la misma foto, recortada o más pequeña, no se repite", try all("fotos").count == 2)

        _ = try store.keep(Post(reading("", "carteles", picture(0, words: "Hoy cerramos a las ocho por la fiesta del barrio. Mañana abrimos como siempre."))))
        _ = try store.keep(Post(reading("", "carteles", picture(0, words: "Se busca gato gris con una mancha blanca en la pata. Responde al nombre de Tornillo."))))
        check("dos carteles con letras distintas", try all("carteles").count == 2)

        _ = try store.keep(Post(reading("Buenos días", "diario", picture(0.2)))); _ = try store.keep(Post(reading("Buenos días", "diario", picture(0.8))))
        check("las mismas palabras con otra foto", try all("diario").count == 2)

        let fixed = try store.keep(Post(reading("Las seis y media", "Cocina")))
        fixed.text = "Las seis y media 🌅"
        check("corregido y leído otra vez", try store.keep(Post(reading("Las seis y media", "cocina"))) === fixed)
        check("lo corregido se queda", fixed.text == "Las seis y media 🌅")
        check("igual que como quedó corregido", try store.keep(Post(reading("Las seis y media 🌅", "Cocina"))) === fixed)

        var verified = reading("De noche el barrio se oye mejor", "alcaldia")
        verified.badge = .government
        let first = try store.keep(Post(reading("De noche el barrio se oye mejor", "alcaldia")))
        check("sin insignia en la captura, no hay", first.badge == nil)
        check("la misma captura otra vez trae su insignia", try store.keep(Post(verified)) === first && first.badge == .government)
        first.name = "Otra persona"
        check("con otro nombre, la insignia no sale", first.badge == nil && first.content.badge == nil)
        first.name = "Nombre"
        check("si vuelve el nombre, vuelve la insignia", first.badge == .government)
        first.handle = "otra_persona"
        check("con otro usuario, tampoco sale", first.badge == nil)
        first.handle = "alcaldia"
        first.text = "De noche el barrio se oye mejor."
        check("corregir el texto no la quita", first.badge == .government)
        first.text = "De noche el barrio se oye mejor"
        let shared = Post(Inbox.Item(Capture(image: picture(0.3), reading: verified)))
        check("por el menú Compartir también llega", shared.badge == .government)

        // Instagram: the user goes alone, and it's known after going through the share menu.
        var insta = reading("Domingo, sin planes.", "ejemplo.uno", picture(0.4))
        insta.isInstagram = true
        let gram = try store.keep(Post(Inbox.Item(Capture(image: picture(0.4), reading: insta))))
        check("de Instagram, sin arroba", gram.isInstagram && gram.content.user == "ejemplo.uno")
        check("de X, con arroba", fixed.content.user == "@Cocina")
        store.delete(gram)

        // The photo with its words cut, and the words in another screenshot, in any order.
        func half(_ user: String, photo: CGImage? = nil, opening: String = "", text: String = "") -> Post {
            var r = reading(text, user, photo)
            (r.name, r.isInstagram, r.opening) = ("", true, opening)
            return Post(Inbox.Item(Capture(image: picture(0.5), reading: r)))
        }
        let walk = "Salí a por pan y volví dos horas después, sin pan y con esta foto. Ha sido el mejor rato."
        for (user, photoFirst) in [("paseo", true), ("vuelta", false)] {
            let halves = [half(user, photo: picture(0.3), opening: "Sali a por pan y volvi dos"), half(user, text: walk)]
            for post in photoFirst ? halves : halves.reversed() { _ = try store.keep(post) }
            let whole = try all(user)
            check("la foto y su pie son un solo post (\(user))", whole.count == 1 && whole[0].text == walk && whole[0].photo != nil)
            _ = try store.keep(half(user, photo: picture(0.3), opening: "Salí a por pan y volví dos")); _ = try store.keep(half(user, text: walk))
            check("capturados otra vez, no se repiten (\(user))", try all(user).count == 1)
            check("ni se vuelven a ofrecer (\(user))", half(user, photo: picture(0.3), opening: "Salí a por pan").isInside(whole[0]) && half(user, text: walk).isInside(whole[0]))
        }
        _ = try store.keep(half("paseo", photo: picture(0.7), opening: "El café estaba helado y")); _ = try store.keep(half("otra", text: walk))
        check("otra foto suya no se queda ese pie", try all("paseo").count == 2 && all("paseo").contains { $0.text.isEmpty })
        check("ni el de otra persona", try all("otra").first?.photo == nil)
        let own = try store.keep(half("corrige", photo: picture(0.9), opening: "Domingo de lluvia en casa"))
        own.text = "Mi pie"
        _ = try store.keep(half("corrige", text: "Domingo de lluvia en casa, con sopa."))
        check("lo escrito a mano no se pisa", own.text == "Mi pie")
        let shown = half("abierto", photo: picture(0.15)), opened = half("abierto", photo: picture(0.15, cut: 3), text: walk)
        _ = try store.keep(shown); _ = try store.keep(opened)
        check("sin pie a la vista, une la misma foto", try all("abierto").count == 1 && all("abierto")[0].text == walk)
        for user in ["paseo", "vuelta", "otra", "corrige", "abierto"] { try all(user).forEach(store.delete) }
        try store.save()

        // What was saved with 1.0 is all there after updating, and it can be changed.
        let before = place.deletingLastPathComponent().appending(path: "uno.store")
        try leaveOld(before)
        let updated = try Posts.open(ModelConfiguration(url: before))
        let moved = try updated.mainContext.fetch(FetchDescriptor<Post>(sortBy: [SortDescriptor(\.createdAt)]))
        check("al actualizar desde la 1.0 no se pierde nada", moved.map(\.text) == ["Post 1", "Post 2", "Post 3"] && moved.allSatisfy { $0.style == .poster && $0.phrase == "Post" && $0.dark == true && $0.content.photo != nil && !$0.isInstagram })
        moved.first?.text = "Cambiado"
        try updated.mainContext.save()
        let again = try Posts.open(ModelConfiguration(url: before))
        check("y se puede seguir cambiando", try again.mainContext.fetch(FetchDescriptor<Post>()).contains { $0.text == "Cambiado" })

        // Another reader sees only what is on the disk.
        let disk = try Posts.open(ModelConfiguration(url: place))
        check("está en el disco al volver de keep", try disk.mainContext.fetchCount(FetchDescriptor<Post>()) == 8)

        print(bad == 0 ? "OK" : "\(bad) mal")
        if bad > 0 { exit(1) }
    }

    /// A wall as 1.0 saved it.
    static func leaveOld(_ place: URL) throws {
        let box = try ModelContainer(for: Schema(versionedSchema: PostsV1.self), configurations: ModelConfiguration(url: place))
        let context = CGContext(data: nil, width: 900, height: 900, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        for i in 1...3 {
            let post = PostsV1.Post(text: "Post \(i)", name: "Nombre", handle: "ejemplo\(i)", createdAt: Date(timeIntervalSinceReferenceDate: Double(i)), styleName: "poster")
            (post.phrase, post.dark, post.photo) = ("Post", true, context.makeImage()!.encoded(as: .jpeg))
            box.mainContext.insert(post)
        }
        try box.mainContext.save()
    }
}
