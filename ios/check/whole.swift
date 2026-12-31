// Checks that a post comes out whole when the author writes hours, scores or
// lists of numbers, which look like the date and the counters of X, that emojis
// don't leave letters behind or take any with them, and that a symbol at the
// edge of the screen doesn't close the app.
import AppKit

let ink = NSColor(srgbRed: 0.059, green: 0.078, blue: 0.098, alpha: 1), dim = NSColor(srgbRed: 0.325, green: 0.392, blue: 0.443, alpha: 1)
let blue = NSColor(srgbRed: 0.114, green: 0.608, blue: 0.941, alpha: 1)

func page(_ body: ((String, CGFloat, CGFloat, CGFloat, NSFont.Weight, NSColor) -> Void) -> Void) -> CGImage {
    let k: CGFloat = 3, w = 402 * k, h = 874 * k
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(w), pixelsHigh: Int(h), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let cg = NSGraphicsContext.current!.cgContext
    NSColor.white.setFill(); cg.fill(CGRect(x: 0, y: 0, width: w, height: h))
    cg.translateBy(x: 0, y: h); cg.scaleBy(x: k, y: -k)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
    body { text, x, y, size, weight, color in
        NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]).draw(at: NSPoint(x: x, y: y))
    }
    return rep.cgImage!
}

/// `next`: the post below, as in the timeline.
func post(_ lines: [String], next: Bool, by handle: String = "ejemplo1") -> CGImage {
    page { text in
        func face(_ y: CGFloat) { NSColor(srgbRed: 0.2, green: 0.4, blue: 0.42, alpha: 1).setFill(); NSBezierPath(ovalIn: NSRect(x: 16, y: y, width: 40, height: 40)).fill() }
        face(70)
        text("Nombre de ejemplo", 64, 71, 16, .bold, ink)
        text(next ? "@\(handle) · 2 h" : "@\(handle)", next ? 218 : 64, next ? 71 : 91, next ? 16 : 15, .regular, dim)
        let left: CGFloat = next ? 64 : 16
        var y: CGFloat = next ? 93 : 124
        for line in lines { if !line.isEmpty { text(line, left, y, 17, .regular, line.hasPrefix("#") ? blue : ink) }; y += 23 }
        text(next ? "12     3     48     1.204" : "18:42 · 23 dic 2026 · 1.204 visualizaciones", left, y + 14, 14, .regular, dim)
        guard next else { return }
        face(y + 60)
        text("Otra persona", 64, y + 61, 16, .bold, ink); text("@ejemplo2 · 3 h", 172, y + 61, 16, .regular, dim)
        text("Esto es de otro post.", 64, y + 83, 17, .regular, ink)
    }
}

@main struct Check {
    static func main() throws {
        var bad = 0
        let posts = [
            ["Hoy he salido a andar", "sin el móvil y sin prisa."],
            ["Vaya partido el de hoy.", "3 - 1", "Y todavía queda la vuelta."],
            ["Mañana en la plaza:", "• 10:00 Apertura", "• 11:30 Taller de pan", "• 18:00 Concierto", "Entrada libre."],
            ["• 10:00 Apertura", "• 11:30 Taller de pan", "Os esperamos."],
            ["Nos vimos a las 18:30 en 2024", "y no hemos vuelto a hablar."],
            ["Los años buenos:", "1998, 2004, 2011", "Los demás, regular."],
            ["Espera un momento", "", "", "", "Ya está."],
            ["“A veces lo que más miedo da es", "que salga bien, porque entonces", "ya no queda excusa.”", "", "— Mi abuela"],
            ["Dice mi vecina: “El pan de ayer”.", "“Sabe mejor tostado.”"],
            ["Espera un momento", "", "", "", "", "", "Un poco más.", "", "Ya está."],
        ]
        for lines in posts {
            for next in [false, true] {
                let r = try ScreenshotReader.read(post(lines, next: next), cpuOnly: true)
                // How the lines are joined is another matter: here, only the words.
                func words(_ text: String) -> [String] { text.split(whereSeparator: \.isWhitespace).map { String($0.replacing(#/[“”]/#, with: "\"")) } }
                if r.isPost, r.handle == "ejemplo1", words(r.text) == words(lines.joined(separator: "\n")) { continue }
                bad += 1
                print("MAL", next ? "timeline" : "post", lines, "→", r.isPost, r.text.debugDescription)
            }
        }
        // Emojis come in as they are, and no letter goes with them, however short the
        // word. Many more of them: emojis.swift.
        let withEmoji = [
            (["TÚ SÍ que lo sabes y ÉL no", "50 % para W o M, y ya", "#EsAsí"], "TÚ SÍ que lo sabes y ÉL no 50 % para W o M, y ya #EsAsí"),
            (["Hoy pan de pueblo🥖 con café", "jajaja😂😂😂 no puede ser"], "Hoy pan de pueblo🥖 con café jajaja😂😂😂 no puede ser"),
            (["Hoy pan 🥖 y café ☕️ en la plaza", "y a casa 🏠"], "Hoy pan 🥖 y café ☕️ en la plaza y a casa 🏠"),
            (["🥖Pan recién hecho", "Vamos equipo💪🏽🔥 que ya queda"], "🥖Pan recién hecho Vamos equipo💪🏽🔥 que ya queda"),
            (["Pan 🥖 & queso 🧀 a las 5", "A Eva le va 🔥 o no"], "Pan 🥖 & queso 🧀 a las 5 A Eva le va 🔥 o no"),
            (["火曜日のパン🥖はおいしい", "今日もいい天気☀️"], "火曜日のパン🥖はおいしい今日もいい天気☀️"),
            (["新しいお店です", "#東京20 #パン屋"], "新しいお店です#東京20#パン屋"),
        ]
        for (lines, expected) in withEmoji {
            let r = try ScreenshotReader.read(post(lines, next: false), cpuOnly: true)
            // How the lines are joined is another matter, and Japanese has no spaces.
            func letters(_ text: String) -> String {
                let isSpaced = !text.contains(where: \.isUnspaced)
                // Some are written in two ways: ☕ and ☕️.
                let plain = String(String.UnicodeScalarView(text.unicodeScalars.filter { $0.value != 0xFE0F }))
                return plain.split(whereSeparator: \.isWhitespace).joined(separator: isSpaced ? " " : "").replacing("＃", with: "#")
            }
            if letters(r.text) == letters(expected) { continue }
            bad += 1
            print("MAL", lines, "→", r.text.debugDescription)
        }
        // The marks of a quote pass for something else, and the row read again on its own
        // gives them back. Nothing else is taken from it.
        for (row, again, expected) in [
            ("unhappyi", "unhappy.”", "unhappy.”"), ("excusaii", "excusa.”", "excusa.”"), ("hola.i", "hola.”", "hola.”"), ("unhappy", "unhappy.\"", "unhappy.\""), ("'Hola a todos", "\"Hola a todos", "\"Hola a todos"),
            ("#Hola a todos", "• \"Hola a todos", "\"Hola a todos"), ("iHola a todos", "\"Hola a todos", "\"Hola a todos"), ("- 'Hola", "- \"Hola", "- \"Hola"),
            ("¿Y si no?", "¿Y si no?", "¿Y si no?"), ("¿Hola?\"", "¿\"Hola?\"", "¿\"Hola?\""), ("#Hola a todos", "#Hola a todos", "#Hola a todos"),
            ("esquí", "esqui", "esquí"), ("esqui", "esqu.\"", "esqu.\""), ("Mañana voy", "Manana voy\"", "Mañana voy"), ("Voy a Bari", "Voy a Bari", "Voy a Bari"),
        ] where PostParser.withMarks(row, from: again) != expected {
            bad += 1
            print("MAL", row, "+", again, "→", PostParser.withMarks(row, from: again))
        }
        for (text, isHalf) in [("'Hola. No sé quéi", true), ("\"Hola\"", false), ("¿Hola", true), ("¿Hola?", false), ("¡Vamos!", false), ("iPhone nuevo", false), ("iSometimes", true), ("I'm fine, it's ok", false), ("'Hola' dijo", false), ("«Hola", true), ("#Hola", false)] where PostParser.isHalfQuoted([text]) != isHalf {
            bad += 1
            print("MAL", text, "is it half a quote?", !isHalf)
        }
        // A "_" can be read as a gap, or as the end of the handle, and what follows go missing
        // or be another line. On the iPhone it does, now and then; here, it's pretended.
        for handle in ["karu_tabun", "ana_okuremasu", "ejemplo_3_2", "_ejemplo_5", "a_ejemplo", "ejemplo_"] {
            for next in [false, true] {
                let image = post(["Hoy he salido a andar", "sin el móvil y sin prisa."], next: next, by: handle), map = PixelMap(image)!
                let lines = try ScreenshotReader.lines(of: image, map, 0..<map.height, cpuOnly: true)
                for (what, change) in [("as it's read", { $0 }), ("with gaps", { $0.replacing("_", with: " ") }), ("cut", { text in
                    let end = text.firstRange(of: "ejemplo_").map(\.upperBound) ?? text.firstRange(of: "_").map(\.upperBound) ?? text.endIndex
                    return String(text[..<end].dropLast()) + (next && end < text.endIndex ? " · 2 h" : "")
                })] as [(String, (String) -> String)] {
                    guard what == "as it's read" || !handle.hasPrefix("_") else { continue }
                    let changed = lines.map { line in
                        var line = line
                        guard line.text.contains("@" + handle.prefix(4)) else { return line }
                        line.text = change(line.text)
                        return line
                    }
                    let r = try PostParser(image: image, map: map, lines: changed) { try ScreenshotReader.recognize($0, cpuOnly: true, corrected: false) }.parse()
                    if r.handle == handle { continue }
                    bad += 1
                    print("MAL", next ? "timeline" : "post", handle, what, "→", r.handle)
                }
            }
        }
        // One that X cuts, when the name is long, stays as it is.
        for handle in ["ejemplo…", "ejemplo_3…"] {
            let r = try ScreenshotReader.read(post(["Hoy he salido a andar"], next: true, by: handle), cpuOnly: true)
            if r.handle != String(handle.dropLast()) { bad += 1; print("MAL", handle, "→", r.handle) }
        }
        // The same with a number at the end of a mention, that passes for a letter.
        do {
            let image = post(["Hoy he salido a andar con", "@ejemplo8 y sin prisa."], next: false), map = PixelMap(image)!
            let lines = try ScreenshotReader.lines(of: image, map, 0..<map.height, cpuOnly: true).map { line in
                var line = line
                line.text = line.text.replacing("@ejemplo8", with: "@ejemplos")
                return line
            }
            let r = try PostParser(image: image, map: map, lines: lines) { try ScreenshotReader.recognize($0, cpuOnly: true, corrected: false) }.parse()
            if !r.text.contains("@ejemplo8 y") { bad += 1; print("MAL", "@ejemplo8 →", r.text.debugDescription) }
        }
        // The one that closed the app: a "+" cut by the right edge, under an "@".
        for (symbol, x) in [("+", 388.0), ("+", 392), ("+", 396), ("›", 392), ("•", 394), ("+.", 390)] {
            let edge = page { text in text("@ejemplo1 mira", 216, 160, 30, .regular, ink); text("@ejemplo2 · 2 h", 306, 643, 11, .regular, ink); text(symbol, x, 692, 24, .regular, ink) }
            _ = try ScreenshotReader.read(edge, cpuOnly: true)
        }
        print(bad == 0 ? "OK" : "\(bad) mal")
        if bad > 0 { exit(1) }
    }
}
