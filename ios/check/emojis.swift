// Checks that the emojis of a post are read: which ones, where they go and with what
// spaces, in the words and in the name. Invented posts with emojis taken by lot,
// always the same ones, drawn as X draws them.
//   check/run.sh emojis        120 posts
//   check/run.sh emojis 500    more
import AppKit

struct Lot: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 { state = state &* 6364136223846793005 &+ 1442695040888963407; return state ^ state >> 29 }
}

func page(dark: Bool, _ body: ((String, CGFloat, CGFloat, CGFloat, NSFont.Weight, NSColor) -> CGFloat) -> Void) -> CGImage {
    let k: CGFloat = 3, w = 402 * k, h = 874 * k
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(w), pixelsHigh: Int(h), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let cg = NSGraphicsContext.current!.cgContext
    (dark ? NSColor.black : .white).setFill(); cg.fill(CGRect(x: 0, y: 0, width: w, height: h))
    cg.translateBy(x: 0, y: h); cg.scaleBy(x: k, y: -k)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
    body { text, x, y, size, weight, color in
        let words = NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color])
        words.draw(at: NSPoint(x: x, y: y))
        return x + words.size().width
    }
    return rep.cgImage!
}

func post(name: String, _ lines: [String], dark: Bool, timeline: Bool) -> CGImage {
    let ink = dark ? NSColor(white: 0.91, alpha: 1) : NSColor(srgbRed: 0.059, green: 0.078, blue: 0.098, alpha: 1)
    let dim = dark ? NSColor(srgbRed: 0.44, green: 0.46, blue: 0.48, alpha: 1) : NSColor(srgbRed: 0.325, green: 0.392, blue: 0.443, alpha: 1)
    return page(dark: dark) { text in
        NSColor(srgbRed: 0.2, green: 0.4, blue: 0.42, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 16, y: 70, width: 40, height: 40)).fill()
        let end = text(name, 64, 71, timeline ? 15 : 16, .bold, ink)
        _ = timeline ? text("@ejemplo1 · 2 h", end + 6, 71, 15, .regular, dim) : text("@ejemplo1", 64, 91, 15, .regular, dim)
        let (left, size, step): (CGFloat, CGFloat, CGFloat) = timeline ? (64, 15, 20) : (16, 17, 23)
        var y: CGFloat = timeline ? 92 : 124
        for line in lines { _ = text(line, left, y, size, .regular, ink); y += step }
        _ = text(timeline ? "12     3     48     1.204" : "18:42 · 23 dic 2026 · 1.204 visualizaciones", left, y + 14, 14, .regular, dim)
    }
}

@main struct Check {
    static func main() throws {
        let numbers = CommandLine.arguments.dropFirst().compactMap { Int($0) }, count = numbers.first ?? 120, from = numbers.dropFirst().first ?? 0
        guard let file = Bundle.main.url(forResource: "Emojis", withExtension: "txt") else { throw CocoaError(.fileNoSuchFile) }
        // The ones that people write, not only the first ones of the list.
        let usual = "😂 ❤️ 🤣 👍 😭 🙏 😘 🥰 😍 😊 🎉 😁 💕 🥺 😅 🔥 ☺️ 🤦 ♥️ 🤷 🙄 😆 🤗 😉 🎂 🤔 👏 🙂 😳 🥳 😎 👌 💜 😔 💪 ✨ 💖 👀 😋 😏 😢 👉 💗 😩 💯 🌹 💞 🎈 💙 😃 😡 💐 😜 🙈 🤞 😄 🤤 🙌 🤪 ❣️ 😀 💋 💀 👇 💔 😌 💓 🤩 🙃 😬 😱 😴 🤭 😐 🌞 😒 😇 🌸 😈 🎶 ✌️ 🎊 🥵 😞 💚 ☀️ 🖤 💰 😚 👑 🎁 💥 🙋 ☹️ 😑 🥴 👈 💩 ✅ 👋 🤮 😤 🤢 🌟 ❗ 😥 🌈 💛 😝 😫 😲 🖕 ‼️ 🔴 🌻 🤯 💃 👊 🤬 🏃 😕 👁️ ⚡ ☕ 🍀 💦 ⭐ 🦋 🤨 🌺 😹 🤘 🌷 💝 💤 🤝 🐰 😓 💘 🍻 😟 😣 🧐 😠 🤠 😻 🌙 😛 🤙 🙊 🇪🇸 🇫🇷 🇮🇹 🇺🇸 🇦🇷 🇲🇽 🇪🇺 🏆 🥇 🚨 📸 🎧 🎹 🏳️‍🌈 👩‍💻 👨‍👩‍👧‍👦 ⚽ ⚫ ❓ ➡️ 📌 1️⃣ 2️⃣ 👍🏽 🙏🏿 👋🏻 💪🏾 🤷🏼‍♀️ 👩🏽‍💻 🙌🏼".split(separator: " ").map(String.init)
        let all = try String(contentsOf: file, encoding: .utf8).split(separator: "\n").flatMap { $0.split(separator: " ").prefix(3) }.map(String.init)
            .filter { emoji in
                // This Mac doesn't have the newest ones.
                let line = CTLineCreateWithAttributedString(NSAttributedString(string: emoji, attributes: [.font: NSFont(name: "AppleColorEmoji", size: 40)!]))
                let fonts = (CTLineGetGlyphRuns(line) as! [CTRun]).map { ((CTRunGetAttributes($0) as NSDictionary)[kCTFontAttributeName] as! NSFont).fontName }
                return CTLineGetTypographicBounds(line, nil, nil, nil) < 52 && fonts.allSatisfy { $0.contains("AppleColorEmoji") }
            }
        let words = "pan café plaza hoy mañana vino campo sin prisa con ganas el la un tren y casa sol luna calle amigos fiesta Barcelona Sevilla nunca siempre algo más libro música playa a de que no sí".split(separator: " ").map(String.init)
        var lot = Lot(state: 20261227)
        for i in 0..<count {
            func emoji() -> String { (Int.random(in: 0..<3, using: &lot) == 0 ? all : usual).randomElement(using: &lot)! }
            var lines: [String] = []
            for _ in 0..<Int.random(in: 1...4, using: &lot) {
                var line = (0..<Int.random(in: 2...5, using: &lot)).map { _ in words.randomElement(using: &lot)! }.joined(separator: " ")
                switch Int.random(in: 0..<8, using: &lot) {
                case 0: line = emoji() + " " + line
                case 1: line += " " + emoji()
                case 2: line += emoji() + emoji()
                case 3: line = line.replacing(" ", with: " \(emoji()) ", maxReplacements: 1)
                case 4: let one = emoji(); line += " " + one + one + one
                case 5: line = emoji() + line
                case 6: line = [emoji(), emoji()].joined(separator: Bool.random(using: &lot) ? " " : "")
                default: break
                }
                lines.append(line)
            }
            let name = "Nombre de ejemplo" + (Int.random(in: 0..<3, using: &lot) == 0 ? " " + emoji() : "")
            guard i >= from else { continue }
            let picture = post(name: name, lines, dark: i % 2 == 1, timeline: i % 3 == 2), r: Reading
            // Apple's reader sometimes stops answering: another program goes on from here.
            do { r = try ScreenshotReader.read(picture, cpuOnly: true) } catch is Patience.GaveUp { print("#stuck \(i)"); exit(2) }
            // How the lines are joined is another matter.
            func flat(_ text: String) -> String { text.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
            let wanted = flat(lines.joined(separator: "\n")), got = flat(r.text)
            let (here, there) = (wanted.filter(\.isEmoji), got.filter(\.isEmoji))
            let isSame = wanted.filter { !$0.isEmoji && $0 != " " } == got.filter { !$0.isEmoji && $0 != " " }
            if r.name != name { print("NOMBRE", name, "→", r.name) }
            if wanted != got { print("MAL \(i)\n   \(wanted)\n   \(got)") }
            // To add them all up: check/run.sh.
            print("#", wanted == got ? 1 : 0, here.count - here.difference(from: there).insertions.count, here.count, isSame ? 0 : 1, r.name == name ? 0 : 1)
            if let folder = ProcessInfo.processInfo.environment["OUT"], wanted != got || r.name != name {
                try NSBitmapImageRep(cgImage: picture).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(folder)/\(i).png"))
            }
        }
    }
}
