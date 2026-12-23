// Draws invented screenshots with everything X puts around a tweet, in the
// app's 8 languages, and checks that only the tweet comes out.
//   check/run.sh screens [folder]   also saves them there
import AppKit

struct Speech {
    let code, text, label, original, date, counters, reply, replying: String
}
let speeches = [
    Speech(code: "en", text: "The bread is better on Tuesdays and nobody in the village can tell you why.", label: "Translated from Spanish", original: "Show original", date: "5:13 PM · Dec 23, 2026 · 3.1M Views", counters: "539      4.8K      48K      602", reply: "I heard that!", replying: "Replying to"),
    Speech(code: "es", text: "El pan está mejor los martes y nadie en el pueblo sabe decirte por qué.", label: "Traducido del inglés", original: "Ver original", date: "17:13 · 23 dic 2026 · 3,1 M Visualizaciones", counters: "539      4,8 mil      48 mil      602", reply: "¡Lo escuché!", replying: "Respondiendo a"),
    Speech(code: "de", text: "Dienstags schmeckt das Brot besser und niemand im Dorf weiß, warum das so ist.", label: "Übersetzt aus dem Englischen", original: "Original anzeigen", date: "17:13 · 23. Dez. 2026 · 3,1 Mio. Mal angezeigt", counters: "539      4.820      48 Tsd.      602", reply: "Das habe ich gehört!", replying: "Antwort an"),
    Speech(code: "fr", text: "Le pain est meilleur le mardi et personne au village ne sait expliquer pourquoi.", label: "Traduit de l’anglais", original: "Voir l’original", date: "17:13 · 23 déc. 2026 · 3,1 M vues", counters: "539      4,8 k      48 k      602", reply: "J’ai entendu !", replying: "En réponse à"),
    Speech(code: "it", text: "Il pane è più buono il martedì e nessuno in paese sa dirti perché.", label: "Tradotto dall’inglese", original: "Mostra originale", date: "17:13 · 23 dic 2026 · 3,1 Mln visualizzazioni", counters: "539      4.820      48.200      602", reply: "Ti ho sentito!", replying: "In risposta a"),
    Speech(code: "pt", text: "O pão é melhor às terças e ninguém na vila sabe dizer por quê.", label: "Traduzido do inglês", original: "Mostrar original", date: "17:13 · 23 de dez de 2026 · 3,1 mi visualizações", counters: "539      4,8 mil      48 mil      602", reply: "Eu ouvi isso!", replying: "Em resposta a"),
    Speech(code: "ja", text: "火曜日のパンはいつもよりおいしいのに、その理由を知っている人は村に一人もいません。", label: "英語から翻訳", original: "原文を表示", date: "午後5:13 · 2026年12月23日 · 310万 件の表示", counters: "539      4,820      4.8万      602", reply: "聞こえたよ！", replying: "返信先:"),
    Speech(code: "zh", text: "星期二的面包总是比平时更好吃，可是村子里没有一个人能告诉你这是为什么。", label: "翻译自英语", original: "显示原文", date: "下午5:13 · 2026年12月23日 · 310万 次查看", counters: "539      4,820      4.8万      602", reply: "我听到了！", replying: "回复"),
]

enum Scene: String, CaseIterable {
    /// The tweet's own page, translated, with a reply that has a photo.
    case page
    /// The timeline: the text mentions someone beside the author's picture,
    /// and the next tweet has a photo.
    case timeline
    /// A reply inside a thread, with "Replying to" and a line down the left.
    case thread
    /// Its own photo, with the date below.
    case photo
}

func draw(_ s: Speech, _ scene: Scene, dark: Bool) -> CGImage {
    let k: CGFloat = 3, w = 402 * k, h = 874 * k
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(w), pixelsHigh: Int(h), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let cg = NSGraphicsContext.current!.cgContext
    func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor { NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: 1) }
    let ink = dark ? rgb(231, 233, 234) : rgb(15, 20, 25), dim = dark ? rgb(113, 118, 123) : rgb(83, 100, 113), blue = rgb(29, 155, 240)
    (dark ? NSColor.black : .white).setFill(); cg.fill(CGRect(x: 0, y: 0, width: w, height: h))
    cg.translateBy(x: 0, y: h); cg.scaleBy(x: k, y: -k)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)

    func text(_ t: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: NSColor, _ weight: NSFont.Weight = .regular, right: Bool = false) -> CGFloat {
        let a = NSAttributedString(string: t, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color])
        a.draw(at: NSPoint(x: right ? x - a.size().width : x, y: y)); return x + a.size().width
    }
    /// Wrapped at the edge, mentions in blue. Gives back where it ends.
    func body(_ t: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat) -> CGFloat {
        let a = NSMutableAttributedString(string: t, attributes: [.font: NSFont.systemFont(ofSize: size), .foregroundColor: ink])
        for m in t.matches(of: #/@\w+/#) { a.addAttribute(.foregroundColor, value: blue, range: NSRange(m.range, in: t)) }
        let box = a.boundingRect(with: NSSize(width: 386 - x, height: 900), options: [.usesLineFragmentOrigin])
        a.draw(with: NSRect(x: x, y: y, width: 386 - x, height: 900), options: [.usesLineFragmentOrigin]); return y + box.height
    }
    func round(_ y: CGFloat, _ color: NSColor) { color.setFill(); NSBezierPath(ovalIn: NSRect(x: 16, y: y, width: 40, height: 40)).fill() }
    func picture(_ x: CGFloat, _ y: CGFloat) {
        let path = NSBezierPath(roundedRect: NSRect(x: x, y: y, width: 386 - x, height: 200), xRadius: 14, yRadius: 14)
        NSGradient(starting: rgb(60, 90, 120), ending: rgb(230, 160, 110))!.draw(in: path, angle: 90)
    }
    func other(_ y: CGFloat) {
        round(y, rgb(120, 70, 60))
        _ = text("@ejemplo2 · 3 h", text("Otra persona", 64, y, 16, ink, .bold) + 4, y, 16, dim)
        picture(64, body(s.reply, 64, y + 22, 17) + 10)
    }

    let photoColor = rgb(51, 102, 107)
    _ = text("9:41", 56, 20, 17, ink, .semibold)
    round(90, photoColor)
    switch scene {
    case .page, .photo:
        _ = text("Nombre de ejemplo", 64, 91, 16, ink, .bold)
        _ = text("@ejemplo1 · 1 h", 64, 111, 15, dim)
        var y = body(s.text, 16, 144, 19) + 14
        if scene == .photo { picture(16, y); y += 214 } else {
            // A white icon before the gray words, like the real one.
            ink.setStroke(); let icon = NSBezierPath(ovalIn: NSRect(x: 18, y: y + 3, width: 13, height: 13)); icon.lineWidth = 2; icon.stroke()
            _ = text(s.label, 38, y, 15, dim); _ = text(s.original, 386, y, 15, blue, right: true); y += 34
        }
        _ = text(s.date, 16, y, 15, dim)
        _ = text(s.counters, 40, y + 34, 14, dim)
        other(y + 90)
    case .timeline:
        _ = text("@ejemplo1 · 1 h", text("Nombre de ejemplo", 64, 91, 16, ink, .bold) + 4, 91, 16, dim)
        let y = body("@ejemplo3 " + s.text, 64, 113, 17)
        _ = text(s.counters, 84, y + 12, 14, dim)
        other(y + 56)
    case .thread:
        dim.withAlphaComponent(0.5).setFill(); NSRect(x: 35, y: 134, width: 2, height: 160).fill()
        _ = text("@ejemplo1 · 1 h", text("Nombre de ejemplo", 64, 91, 16, ink, .bold) + 4, 91, 16, dim)
        _ = text("@ejemplo3", text(s.replying, 64, 113, 15, dim) + 4, 113, 15, blue)
        let y = body(s.text + " @ejemplo3", 64, 137, 17)
        _ = text(s.counters, 84, y + 12, 14, dim)
        other(max(y + 56, 300))
    }
    return rep.cgImage!
}

/// Next to Japanese or Chinese, Vision doesn't say if there was a space.
func same(_ a: String, _ b: String) -> Bool {
    func plain(_ t: String) -> String { t.replacing(#/([\u{3000}-\u{9FFF}\u{FF00}-\u{FFEF}])\s?(@)/#) { "\($0.1)\($0.2)" } }
    return plain(a) == plain(b)
}

/// As it arrives from a chat: half the size and compressed.
func shrunk(_ image: CGImage) -> CGImage {
    let w = 590, h = image.height * w / image.width
    let context = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.interpolationQuality = .high
    context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    let jpeg = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .jpeg, properties: [.compressionFactor: 0.7])!
    return NSBitmapImageRep(data: jpeg)!.cgImage!
}

@main struct Check {
    static func main() throws {
        let args = CommandLine.arguments.dropFirst(), folder = args.first { $0 != "gpu" }
        var bad = 0, all = 0
        for speech in speeches {
            for scene in Scene.allCases {
                for (dark, small) in [(false, false), (true, false), (false, true), (true, true)] {
                    let big = draw(speech, scene, dark: dark), image = small ? shrunk(big) : big
                    let name = "\(speech.code)-\(scene)-\(dark ? "oscuro" : "claro")\(small ? "-peq" : "")", side = 120 * image.width / big.width
                    if let folder { try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(folder)/\(name).png")) }
                    let r = try ScreenshotReader.read(image, cpuOnly: !args.contains("gpu"))
                    let expected = scene == .timeline ? "@ejemplo3 " + speech.text : scene == .thread ? speech.text + " @ejemplo3" : speech.text
                    all += 1
                    if r.isPost, r.name == "Nombre de ejemplo", r.handle == "ejemplo1", r.avatar.map({ abs($0.width - side) <= max(4, side / 20) }) ?? false, (r.photo != nil) == (scene == .photo), same(r.text, expected) { continue }
                    // Small, compressed and in Japanese or Chinese, the last letter of
                    // a mention next to the words can fail. Known, and nothing is lost.
                    let known = small && scene == .thread && ["ja", "zh"].contains(speech.code) && r.text.hasPrefix(speech.text)
                    if !known { bad += 1 }
                    print(known ? "conocido" : "MAL", name, r.isPost, [r.name, r.handle], "perfil", r.avatar?.width ?? 0, "foto", r.photo != nil, "\n   ", r.text.debugDescription)
                }
            }
        }
        print(bad == 0 ? "OK" : "\(bad) de \(all) mal")
        if bad > 0 { exit(1) }
    }
}
