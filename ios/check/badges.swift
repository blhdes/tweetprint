// Draws invented screenshots with every verified badge, light and dark, as a
// post and as in the timeline, and checks that the name comes out clean.
// The badge is Apple's "checkmark.seal.fill" symbol, tinted: X's own is not here.
import AppKit

struct Shot { var name: String, badge: String, dark: Bool, oneLine: Bool, affiliate: Bool }
let tints: [String: NSColor] = [
    "azul": NSColor(srgbRed: 0.114, green: 0.608, blue: 0.941, alpha: 1),
    "dorada": NSColor(srgbRed: 0.85, green: 0.65, blue: 0.10, alpha: 1),
    "gris": NSColor(srgbRed: 0.51, green: 0.604, blue: 0.671, alpha: 1)]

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
    if let tint = tints[s.badge] {
        // White check on the colored seal, like the real one.
        let conf = NSImage.SymbolConfiguration(pointSize: 14.5, weight: .regular).applying(.init(paletteColors: [.white, tint]))
        let img = NSImage(systemSymbolName: "checkmark.seal.fill", accessibilityDescription: nil)!.withSymbolConfiguration(conf)!
        img.draw(in: NSRect(x: x, y: 72.5, width: 17, height: 17), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        x += 20
    }
    if s.affiliate {
        // A black logo, the hardest one: it has the color of the name.
        (s.badge == "dorada" && !s.dark ? NSColor.black : NSColor(srgbRed: 0.1, green: 0.1, blue: 0.45, alpha: 1)).setFill()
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
        var bad = 0, all = 0
        for name in ["Marta", "Nombre de ejemplo", "Henry V", "Ayuntamiento IA", "Ángela Muñoz", "Íñigo Güell"] {
            for badge in ["ninguna", "azul", "dorada", "gris"] {
                for (dark, oneLine) in [(false, false), (false, true), (true, false), (true, true)] {
                    for affiliate in ["azul", "dorada"].contains(badge) ? [false, true] : [false] {
                        let shot = Shot(name: name, badge: badge, dark: dark, oneLine: oneLine, affiliate: affiliate)
                        let image = draw(shot)
                        let r = try ScreenshotReader.read(image, cpuOnly: !CommandLine.arguments.contains("gpu"))
                        all += 1
                        if try ScreenshotReader.mayHoldPost(image), r.isPost, r.name == name, r.handle == "ejemplo1", r.avatar != nil, r.text == "Perder el tren y que no importe.\nVolver andando a casa." { continue }
                        bad += 1
                        print("MAL", shot, "→", r.isPost, [r.name, r.handle, r.text])
                    }
                }
            }
        }
        print(bad == 0 ? "OK" : "\(bad) de \(all) mal")
        if bad > 0 { exit(1) }
    }
}
