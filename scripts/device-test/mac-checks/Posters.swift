import SwiftUI
import UIKit

/// The profile picture at the foot of Poster: where it goes, when it isn't there,
/// and that the words never reach it.
@MainActor
enum Posters {
    /// Ángela's color, and how far from it still counts.
    private static let violet = (89, 51, 128)

    static func all() throws {
        let reading = SandboxWorld.capture("colores").reading
        for dark in [false, true] {
            let mode = dark ? "dark" : "light"
            // 7 u wide, against the margin: x from 9 to 16 u, and the same from below.
            let page = try pixels(reading, .poster, dark: dark), place = CGRect(x: 9, y: 125 - 16, width: 7, height: 7)
            let inside = page.violet(in: place), all = page.violet(in: CGRect(x: 0, y: 0, width: 100, height: 125))
            MacChecks.check("Poster, \(mode): the picture is at the foot, on the left", inside > 0.45 && all * 100 * 125 < inside * 7 * 7 * 1.05, String(format: "%.0f %% of its place, and %.1f u² of it in all", inside * 100, all * 100 * 125))
            MacChecks.check("Poster, \(mode): the user is beside it", page.ink(in: CGRect(x: 18, y: 125 - 14.5, width: 14, height: 4), dark: dark) > 0.05)
        }
        var alone = reading
        alone.handle = ""
        MacChecks.check("Without the user, no picture either", try pixels(alone, .poster).violet(in: whole) == 0)
        var bare = reading
        bare.avatar = nil
        let signature = try pixels(bare, .poster).ink(in: CGRect(x: 9, y: 125 - 11.5, width: 14, height: 3), dark: false)
        MacChecks.check("Without the picture, the user is against the margin", signature > 0.05, String(format: "%.2f", signature))
        MacChecks.check("Mono has no picture", try pixels(reading, .mono).violet(in: whole) == 0)
        try words()
        try widget()
    }

    private static let whole = CGRect(x: 0, y: 0, width: 100, height: 125)

    /// From the shortest to one that fills the page: nothing in the 5 u over the foot.
    private static func words() throws {
        let long = SandboxWorld.capture("largo").reading
        var endless = long
        endless.text = Array(repeating: long.text, count: 4).joined(separator: "\n\n")
        for format in [PageFormat.portrait, .square, .story] {
            let height = 100 * format.ratio, margin = format == .story ? 0.13 * height : 9
            for (name, reading) in SandboxCapture.named.map({ ($0.0, $0.1.reading) }) + [("four times the longest", endless)] {
                let ink = try pixels(reading, .poster, format).ink(in: CGRect(x: 0, y: height - margin - 7 - 5, width: 100, height: 4.8), dark: false)
                if ink > 0 { MacChecks.check("The words of «\(name)» don't reach the foot, \(format.rawValue)", false, "\(ink)") }
            }
            MacChecks.check("In \(format.rawValue), no words reach the foot", true)
        }
    }

    private static func widget() throws {
        let post = Post(SandboxWorld.capture("colores").reading)
        for (style, isLock, handle, expected) in [(PostStyle.classic, false, "ejemplo3", true), (.poster, false, "ejemplo3", true), (.mono, false, "ejemplo3", false), (.poster, true, "ejemplo3", false), (.poster, false, "", false)] {
            post.style = style
            post.handle = handle
            Shelf.fill(with: [post])
            guard let tweet = Shelf.tweets().first else { return MacChecks.check("The widget has the post", false) }
            let space = WidgetTweet.Space(size: isLock ? CGSize(width: 160, height: 72) : CGSize(width: 138, height: 138), isLockScreen: isLock)
            let renderer = ImageRenderer(content: WidgetTweet(tweet: tweet, space: space, dark: false, look: Look()))
            renderer.scale = 3
            guard let image = renderer.cgImage else { return MacChecks.check("The widget can be drawn", false) }
            let isThere = Pixels(image).violet(in: CGRect(x: 0, y: 0, width: 100, height: 100 * CGFloat(image.height) / CGFloat(image.width))) > 0.003
            MacChecks.check("The widget in \(style.rawValue)\(isLock ? ", on the Lock Screen" : "")\(handle.isEmpty ? ", without the user" : ""): \(expected ? "with" : "without") the picture", isThere == expected)
        }
    }

    static func pixels(_ reading: Reading, _ style: PostStyle, _ format: PageFormat = .portrait, dark: Bool = false) throws -> Pixels {
        Pixels(try Exporter.image(PostCanvas(content: PostContent(reading), style: style, format: format, dark: dark)))
    }

    /// An image, measured in u: 1% of its width.
    struct Pixels {
        private let bytes: [UInt8], width: Int, height: Int

        init(_ image: CGImage) {
            (width, height) = (image.width, image.height)
            var bytes = [UInt8](repeating: 0, count: width * height * 4)
            let context = CGContext(data: &bytes, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            self.bytes = bytes
        }

        /// How much of that part isn't the same in another image of the same size.
        func changed(from other: Pixels, in place: CGRect) -> Double {
            guard width == other.width, height == other.height else { return 1 }
            let u = CGFloat(width) / 100
            let columns = max(0, Int(place.minX * u))..<min(width, Int(place.maxX * u)), rows = max(0, Int(place.minY * u))..<min(height, Int(place.maxY * u))
            var found = 0
            for y in rows {
                for x in columns {
                    let at = (y * width + x) * 4
                    if (0..<3).reduce(0, { $0 + abs(Int(bytes[at + $1]) - Int(other.bytes[at + $1])) }) > 100 { found += 1 }
                }
            }
            return Double(found) / Double(max(1, rows.count * columns.count))
        }

        /// From the first row with something on the page to the last, in u. In light mode.
        func writtenRows() -> Range<Double> {
            let written = (0..<height).filter { y in (0..<width).contains { x in (0..<3).contains { bytes[(y * width + x) * 4 + $0] < 160 } } }
            guard let first = written.first, let last = written.last else { return 0..<0 }
            return Double(first) * 100 / Double(width)..<Double(last + 1) * 100 / Double(width)
        }
        /// How wide the only black button of the picture is, and what's written in it, in dots.
        func button() -> (whole: Int, name: Int) {
            func sum(_ x: Int, _ y: Int) -> Int { (0..<3).reduce(0) { $0 + Int(bytes[(y * width + x) * 4 + $1]) } }
            let rows = (0..<height).filter { y in (0..<width).contains { sum($0, y) < 180 } }
            guard let first = rows.first, let last = rows.last else { return (0, 0) }
            let middle = (first + last) / 2, black = (0..<width).filter { sum($0, middle) < 180 }
            guard let from = black.first, let to = black.last else { return (0, 0) }
            // Away from the ends, that are round.
            let written = (from...to).filter { x in (middle - 14...middle + 14).contains { sum(x, $0) > 600 } }.filter { $0 > from + 20 && $0 < to - 20 }
            return (to - from + 1, written.isEmpty ? 0 : written.last! - written.first! + 1)
        }
        func darkDots() -> Int { stride(from: 0, to: bytes.count, by: 4).filter { bytes[$0] < 160 && bytes[$0 + 3] > 0 }.count }

        func violet(in place: CGRect) -> Double {
            share(of: place) { r, g, b in abs(r - Posters.violet.0) + abs(g - Posters.violet.1) + abs(b - Posters.violet.2) < 40 }
        }
        /// Anything that isn't the page.
        func ink(in place: CGRect, dark: Bool) -> Double {
            share(of: place) { r, g, b in dark ? r + g + b > 200 : r + g + b < 565 }
        }

        func share(of place: CGRect, _ counts: (Int, Int, Int) -> Bool) -> Double {
            let u = CGFloat(width) / 100
            let columns = max(0, Int(place.minX * u))..<min(width, Int(place.maxX * u)), rows = max(0, Int(place.minY * u))..<min(height, Int(place.maxY * u))
            var found = 0
            for y in rows {
                for x in columns {
                    let at = (y * width + x) * 4
                    if counts(Int(bytes[at]), Int(bytes[at + 1]), Int(bytes[at + 2])) { found += 1 }
                }
            }
            return Double(found) / Double(max(1, rows.count * columns.count))
        }
    }
}
