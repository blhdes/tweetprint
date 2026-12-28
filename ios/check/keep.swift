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

        // Another reader sees only what is on the disk.
        let disk = try Posts.open(ModelConfiguration(url: place))
        check("está en el disco al volver de keep", try disk.mainContext.fetchCount(FetchDescriptor<Post>()) == 8)

        print(bad == 0 ? "OK" : "\(bad) mal")
        if bad > 0 { exit(1) }
    }
}
