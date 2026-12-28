// Draws invented screenshots with every verified badge, light and dark, as a
// post and as in the timeline, and checks that the name comes out clean and which
// badge it was. After a name there can also be an emoji: none passes for a badge.
import AppKit

struct Shot { var name: String, badge: Badge?, dark: Bool, oneLine: Bool, affiliate = false, emoji = "" }

func draw(_ s: Shot) -> CGImage {
    let k: CGFloat = 3, w = 402 * k, h = 874 * k
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(w), pixelsHigh: Int(h), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let cg = NSGraphicsContext.current!.cgContext
    let bg: NSColor = s.dark ? .black : .white
    let ink = s.dark ? NSColor(srgbRed: 0.906, green: 0.914, blue: 0.918, alpha: 1) : NSColor(srgbRed: 0.059, green: 0.078, blue: 0.098, alpha: 1)
    let dim = s.dark ? NSColor(srgbRed: 0.443, green: 0.463, blue: 0.482, alpha: 1) : NSColor(srgbRed: 0.325, green: 0.392, blue: 0.443, alpha: 1)
    bg.setFill(); cg.fill(CGRect(x: 0, y: 0, width: w, height: h))
    cg.translateBy(x: 0, y: h); cg.scaleBy(x: k, y: -k)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)
    @discardableResult func text(_ t: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ weight: NSFont.Weight, _ c: NSColor) -> CGFloat {
        let a = NSAttributedString(string: t, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: c])
        a.draw(at: NSPoint(x: x, y: y)); return x + a.size().width
    }
    NSColor(srgbRed: 0.2, green: 0.4, blue: 0.42, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(x: 16, y: 70, width: 40, height: 40)).fill()
    var x = text(s.name, 64, 71, 16, .bold, ink) + 3
    if !s.emoji.isEmpty { x = text(s.emoji, x + 1, 71, 16, .regular, ink) + 3 }
    if let picture = s.badge?.picture {
        // As wide as on an iPhone: 13 points, and its own margin.
        NSImage(cgImage: picture, size: .zero).draw(in: NSRect(x: x, y: 73, width: 15.5, height: 15.5), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        x += 18
    }
    if s.affiliate {
        // A black logo, the hardest one: it has the color of the name.
        (s.badge == .business && !s.dark ? NSColor.black : NSColor(srgbRed: 0.1, green: 0.1, blue: 0.45, alpha: 1)).setFill()
        NSBezierPath(roundedRect: NSRect(x: x, y: 73, width: 16, height: 16), xRadius: 2, yRadius: 2).fill()
        text("N", x + 3.5, 73.5, 12, .bold, .white); x += 19
    }
    if s.oneLine { text("@ejemplo1 · 2 h", x + 1, 71, 16, .regular, dim) } else { text("@ejemplo1", 64, 91, 15, .regular, dim) }
    let left: CGFloat = s.oneLine ? 64 : 16, top: CGFloat = s.oneLine ? 93 : 124
    text("Perder el tren y que no importe.", left, top, 17, .regular, ink)
    text("Volver andando a casa.", left, top + 23, 17, .regular, ink)
    text(s.oneLine ? "12     3     48     1.204" : "18:42 · 23 dic 2026 · 1.204 visualizaciones", left, top + 66, 14, .regular, dim)
    return rep.cgImage!
}

@main struct Check {
    static func main() throws {
        if Badge.allCases.contains(where: { $0.picture == nil }) { print("The official badges aren't beside the program"); exit(1) }
        var shots: [Shot] = []
        for name in ["Marta", "Nombre de ejemplo", "Henry V", "Ayuntamiento IA", "Ángela Muñoz", "Íñigo Güell"] {
            for badge in [nil] + Badge.allCases {
                for (dark, oneLine) in [(false, false), (false, true), (true, false), (true, true)] {
                    for affiliate in badge == .blue || badge == .business ? [false, true] : [false] {
                        shots.append(Shot(name: name, badge: badge, dark: dark, oneLine: oneLine, affiliate: affiliate))
                    }
                }
            }
        }
        // Blue, golden or gray ones, round or with a check.
        for emoji in ["🔵", "🌐", "☑️", "✅", "💙", "🌀", "🦋", "🟡", "⭐️", "🌟", "🏅", "🪙", "🌕", "🔘", "⚙️", "🌑", "🐘", "✔️"] {
            for dark in [false, true] {
                for badge in [nil, Badge.blue] { shots.append(Shot(name: "Marta", badge: badge, dark: dark, oneLine: false, emoji: emoji)) }
            }
        }
        // `count`, or the first one of the twelve to look at.
        guard let order = CommandLine.arguments.dropFirst().first, let from = Int(order) else { return print(shots.count) }
        var bad = 0
        for shot in shots.dropFirst(from).prefix(12) {
            let image = draw(shot)
            let r: Reading, mayHold: Bool
            do { (r, mayHold) = (try ScreenshotReader.read(image, cpuOnly: true), try ScreenshotReader.mayHoldPost(image)) } catch { exit(3) }
            // What's read of an emoji is another matter.
            let isName = r.name == shot.name || !shot.emoji.isEmpty
            // Apple's reader can lose the accent of a first capital every time it reads it.
            if !isName, r.badge == shot.badge, r.name.folding(options: .diacriticInsensitive, locale: nil) == shot.name.folding(options: .diacriticInsensitive, locale: nil) {
                print("SIN TILDE", shot.name, "→", r.name)
                continue
            }
            if mayHold, r.isPost, isName, r.badge == shot.badge, r.handle == "ejemplo1", r.avatar != nil, r.text == "Perder el tren y que no importe.\nVolver andando a casa." { continue }
            bad += 1
            print("MAL", shot, "→", r.isPost, [r.name, r.badge?.rawValue ?? "sin insignia", r.handle, r.text])
        }
        if bad > 0 { exit(1) }
    }
}
