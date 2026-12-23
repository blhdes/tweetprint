// Checks what the app takes for a tweet when it looks by itself: every invented
// tweet in check/captures, and none of these invented screens.
import AppKit

func page(_ file: String, dark: Bool = false, _ body: (_ t: (String, CGFloat, CGFloat, CGFloat, NSFont.Weight, NSColor) -> Void, _ circle: (CGFloat, CGFloat, CGFloat) -> Void, _ box: (NSRect, NSColor) -> Void) -> Void) -> (String, CGImage) {
    let k: CGFloat = 3, w = 402 * k, h = 874 * k
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(w), pixelsHigh: Int(h), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep); let cg = NSGraphicsContext.current!.cgContext
    (dark ? NSColor.black : .white).setFill(); cg.fill(CGRect(x: 0, y: 0, width: w, height: h)); cg.translateBy(x: 0, y: h); cg.scaleBy(x: k, y: -k)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
    body({ s, x, y, size, weight, c in NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: c]).draw(in: NSRect(x: x, y: y, width: 390 - x, height: 400)) },
         { x, y, d in NSColor(srgbRed: 0.6, green: 0.3, blue: 0.2, alpha: 1).setFill(); NSBezierPath(ovalIn: NSRect(x: x, y: y, width: d, height: d)).fill() },
         { r, c in c.setFill(); NSBezierPath(roundedRect: r, xRadius: 14, yRadius: 14).fill() })
    return (file, rep.cgImage!)
}
@main struct Check {
    static func main() throws {
        let g = NSColor.gray, k = NSColor.black, w = NSColor.white
        let others = [
            page("chat") { t, c, b in t("Marta", 170, 60, 17, .semibold, k); b(NSRect(x: 16, y: 120, width: 260, height: 44), NSColor(white: 0.92, alpha: 1)); t("¿Has visto lo de @ejemplo2?", 28, 132, 17, .regular, k); b(NSRect(x: 150, y: 180, width: 236, height: 44), .systemBlue); t("Sí, me lo pasó @ejemplo1", 162, 192, 17, .regular, w); t("Hoy 18:42", 170, 240, 12, .regular, g) },
            page("grupo") { t, c, b in c(16, 100, 34); t("Marta", 60, 98, 13, .semibold, g); t("@ejemplo1 mira esto cuando puedas", 60, 116, 17, .regular, k); t("18:42", 340, 120, 12, .regular, g); c(16, 170, 34); t("Jordi", 60, 168, 13, .semibold, g); t("Luego lo miro", 60, 186, 17, .regular, k); t("18:44", 340, 190, 12, .regular, g) },
            page("articulo") { t, c, b in t("Una tarde cualquiera", 20, 100, 28, .bold, k); t("Por alguien · 23 dic 2026", 20, 150, 14, .regular, g); t("El tren llegó tarde y nadie miró el reloj. En el andén había una señora con una maceta y un perro que esperaba a otra persona. Escríbenos a hola@ejemplo.com si quieres contarnos la tuya.", 20, 190, 18, .regular, k) },
            page("canal") { t, c, b in b(NSRect(x: 16, y: 60, width: 370, height: 90), .systemTeal); c(16, 170, 72); t("Canal de ejemplo", 104, 172, 24, .bold, k); t("@canalejemplo", 104, 204, 13, .regular, k); t("1.204 suscriptores · 87 vídeos", 104, 222, 13, .regular, g); t("Vídeos de cocina lenta y paseos cortos.", 16, 260, 15, .regular, k); t("Inicio   Vídeos   Shorts", 16, 320, 16, .semibold, k) },
            page("ajustes") { t, c, b in t("Ajustes", 20, 80, 32, .bold, k); for (i, s) in ["Modo avión", "Wi-Fi", "Bluetooth", "Batería", "Notificaciones", "Pantalla y brillo"].enumerated() { t(s, 60, 150 + CGFloat(i) * 48, 17, .regular, k) } },
            page("video", dark: true) { t, c, b in b(NSRect(x: 0, y: 60, width: 402, height: 640), .systemIndigo); t("@ejemplo1", 16, 720, 17, .semibold, w); t("Cuando llegas a casa y ya está hecha la cena #domingo", 16, 746, 15, .regular, w) },
            page("mapa") { t, c, b in b(NSRect(x: 0, y: 0, width: 402, height: 560), .systemGreen); t("Estación de tren", 20, 590, 24, .bold, k); t("12 min andando", 20, 624, 17, .regular, g) },
            page("nota") { t, c, b in t("Lista", 20, 90, 30, .bold, k); t("pan\naceite\nescribir a @ejemplo2\ncambiar la bombilla", 20, 140, 18, .regular, k) },
        ]
        var bad = 0
        let clock = ContinuousClock(), cpuOnly = !CommandLine.arguments.contains("gpu")
        func isTweet(_ image: CGImage) throws -> Bool { try ScreenshotReader.mayHoldPost(image) && ScreenshotReader.read(image, cpuOnly: cpuOnly).isPost }
        for (name, image) in others where try isTweet(image) {
            bad += 1
            print("MAL: pasa por tweet:", name)
        }
        for path in CommandLine.arguments.dropFirst() where path.hasSuffix(".png") {
            guard let image = NSImage(contentsOfFile: path)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { print("can't open", path); exit(1) }
            var found = false
            let filter = try clock.measure { _ = try ScreenshotReader.mayHoldPost(image) }, all = try clock.measure { found = try isTweet(image) }
            print((path as NSString).lastPathComponent, "filtro", filter, "entero", all)
            if !found { bad += 1; print("MAL: no lo encuentra:", path) }
        }
        print(bad == 0 ? "OK" : "\(bad) mal")
        if bad > 0 { exit(1) }
    }
}
