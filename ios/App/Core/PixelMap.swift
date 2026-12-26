import CoreGraphics

/// The pixels of a screenshot, and what counts as "background" in it.
/// Coordinates are pixels from the top left corner.
nonisolated struct PixelMap {
    let width: Int
    let height: Int
    let background: (r: Int, g: Int, b: Int)
    private let bytes: [UInt8]

    init?(_ image: CGImage) {
        let (w, h) = (image.width, image.height)
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard drawn, w > 40, h > 40 else { return nil }
        self.width = w
        self.height = h
        self.bytes = bytes

        background = Self.background(in: bytes, width: w, height: h, x: Self.edge(w))
    }

    /// The same background, without keeping all the pixels: before it's read, the
    /// screenshot is already on screen. Nil if there's nothing to see in it.
    static func background(of image: CGImage) -> CGColor? {
        let (w, h) = (image.width, image.height)
        var bytes = [UInt8](repeating: 0, count: h * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: 1, height: h, bitsPerComponent: 8, bytesPerRow: 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: -edge(w), y: 0, width: w, height: h))
            return true
        }
        guard drawn, w > 40, h > 40 else { return nil }
        return color(background(in: bytes, width: 1, height: h, x: 0))
    }

    static func color(_ c: (r: Int, g: Int, b: Int)) -> CGColor { CGColor(red: CGFloat(c.r) / 255, green: CGFloat(c.g) / 255, blue: CGFloat(c.b) / 255, alpha: 1) }

    /// How far the column that's looked at is from the left.
    private static func edge(_ width: Int) -> Int { max(2, width / 130) }

    /// The most common color down the left edge, where posts never have anything.
    private static func background(in bytes: [UInt8], width: Int, height: Int, x: Int) -> (r: Int, g: Int, b: Int) {
        var votes: [Int: Int] = [:]
        for y in stride(from: height / 10, to: height * 9 / 10, by: 3) {
            let i = (y * width + x) * 4
            votes[Int(bytes[i]) << 16 | Int(bytes[i + 1]) << 8 | Int(bytes[i + 2]), default: 0] += 1
        }
        let top = votes.max { $0.value < $1.value }?.key ?? 0xFFFFFF
        return (top >> 16 & 255, top >> 8 & 255, top & 255)
    }

    /// `true` if something is drawn at this pixel.
    func isInk(_ x: Int, _ y: Int) -> Bool {
        let i = (y * width + x) * 4
        return max(abs(Int(bytes[i]) - background.r), abs(Int(bytes[i + 1]) - background.g), abs(Int(bytes[i + 2]) - background.b)) > 14
    }

    /// The pixels between two edges. A box can start or end outside the image.
    private func span(_ start: CGFloat, _ end: CGFloat, within all: Range<Int>) -> Range<Int> {
        let first = min(max(Int(start), all.lowerBound), all.upperBound)
        return first..<max(first, min(Int(end), all.upperBound))
    }

    /// `true` if what is drawn in this box has color, unlike black or white text.
    func isColorful(_ box: CGRect) -> Bool { color(box) > 0.5 }

    /// `true` if there is a black or white letter in this box, beside something
    /// with color.
    func holdsLetter(_ box: CGRect) -> Bool {
        let rows = span(box.minY, box.maxY, within: 0..<height), columns = span(box.minX, box.maxX, within: 0..<width)
        let colored = columns.filter { x in rows.contains { isInk(x, $0) && contrast(x, $0) == 0 } }
        guard let first = colored.first, let last = colored.last else { return true }
        return columns.count { x in (x < first - 2 || x > last + 2) && rows.contains { contrast(x, $0) > 0.5 } } > rows.count / 15
    }

    /// What is drawn in this box, from left to right, split wherever there is a
    /// gap.
    func blocks(in box: CGRect) -> [CGRect] {
        let rows = span(box.minY, box.maxY, within: 0..<height)
        return span(box.minX, box.maxX, within: 0..<width).reduce(into: []) { out, x in
            guard let top = rows.first(where: { isInk(x, $0) }), let bottom = rows.last(where: { isInk(x, $0) }) else { return }
            let column = CGRect(x: x, y: top, width: 1, height: bottom - top + 1)
            if let last = out.last, column.minX - last.maxX < 2 { out[out.count - 1] = last.union(column) } else { out.append(column) }
        }
    }

    /// How much of what is drawn in this box has color, from 0 to 1.
    func color(_ box: CGRect) -> Double {
        var ink = 0, colored = 0
        for y in span(box.minY, box.maxY, within: 0..<height) {
            for x in span(box.minX, box.maxX, within: 0..<width) where isInk(x, y) {
                let i = (y * width + x) * 4
                let rgb = [bytes[i], bytes[i + 1], bytes[i + 2]].map(Int.init)
                ink += 1
                if rgb.max()! - rgb.min()! > 70 { colored += 1 }
            }
        }
        return ink > 0 ? Double(colored) / Double(ink) : 0
    }

    /// `true` if this text is written in gray. Colored words don't count.
    func isGray(_ box: CGRect) -> Bool { strength(box).map { $0 < 0.2 } ?? false }

    /// How much of the text without color is as black or white as it can be,
    /// from 0 to 1. Nil if most of it has color.
    func strength(_ box: CGRect) -> Double? {
        let page = background.r + background.g + background.b
        let strongest = Double(max(page, 765 - page))
        func tone(_ x: Int, _ y: Int) -> (contrast: Int, colorful: Bool) {
            let i = (y * width + x) * 4, (r, g, b) = (Int(bytes[i]), Int(bytes[i + 1]), Int(bytes[i + 2]))
            return (abs(r + g + b - page), max(r, g, b) - min(r, g, b) > 70)
        }
        var strong = 0, plain = 0, colorful = 0
        for y in span(box.minY, box.maxY, within: 0..<height) {
            for x in span(box.minX, box.maxX, within: 1..<width - 1) where isInk(x, y) {
                // Only the middle of each stroke: in a small screenshot the
                // edges are soft, and a blue word would have gray ones.
                let here = tone(x, y)
                guard here.contrast >= tone(x - 1, y).contrast, here.contrast >= tone(x + 1, y).contrast else { continue }
                if here.colorful { colorful += 1; continue }
                plain += 1
                if Double(here.contrast) > strongest * 0.72 { strong += 1 }
            }
        }
        return plain * 2 < colorful || plain == 0 ? nil : Double(strong) / Double(plain)
    }

    /// The image in strips a bit wider than tall, cut where nothing is drawn so
    /// no letter is split. Empty ones are left out.
    func strips() -> [Range<Int>] {
        // The line that joins the posts of a thread doesn't count as drawn.
        let blank = (0..<height).map { y in
            var ink = 0
            for x in 0..<width where isInk(x, y) { ink += 1; if ink > width / 150 { return false } }
            return true
        }
        var out: [Range<Int>] = [], start = 0
        while start < height {
            var cut = min(height, start + width * 7 / 10)
            if cut < height {
                // The middle of the widest gap in the second half.
                var best = 0, run = 0
                for y in start + width * 7 / 20..<cut {
                    run = blank[y] ? run + 1 : 0
                    best = max(best, run)
                }
                run = 0
                for y in start + width * 7 / 20..<cut where best > 0 {
                    run = blank[y] ? run + 1 : 0
                    if run == best { cut = y - best / 2; break }
                }
            }
            if blank[start..<cut].contains(false) { out.append(start..<cut) }
            start = cut
        }
        return out
    }

    /// How far a pixel is from the background, from 0 to 1. Pixels with color
    /// count as 0: names are always black or white.
    func contrast(_ x: Int, _ y: Int) -> Double {
        let i = (y * width + x) * 4
        let (r, g, b) = (Int(bytes[i]), Int(bytes[i + 1]), Int(bytes[i + 2]))
        guard max(r, g, b) - min(r, g, b) <= 70 else { return 0 }
        return Double(abs(r + g + b - background.r - background.g - background.b)) / 765
    }

    /// The letters drawn in a box, from left to right. The dot of an "i" or a
    /// "j" goes with its letter.
    func shapes(in box: CGRect) -> [CGRect] {
        let (x0, y0, w, h) = (Int(box.minX), Int(box.minY), Int(box.width), Int(box.height))
        guard w > 0, h > 0, x0 >= 0, y0 >= 0, x0 + w <= width, y0 + h <= height else { return [] }
        let tones = (0..<w * h).map { contrast(x0 + $0 % w, y0 + $0 / w) }
        let strongest = tones.max() ?? 0
        // Half the tone: the soft edges of two letters can touch.
        var left = tones.map { $0 > strongest / 2 }, found: [CGRect] = []
        for first in left.indices where left[first] {
            left[first] = false
            var pending = [first], shape = CGRect.null
            while let i = pending.popLast() {
                let (x, y) = (i % w, i / w)
                shape = shape.union(CGRect(x: x0 + x, y: y0 + y, width: 1, height: 1))
                for ny in max(0, y - 1)...min(h - 1, y + 1) { for nx in max(0, x - 1)...min(w - 1, x + 1) where left[ny * w + nx] {
                    left[ny * w + nx] = false
                    pending.append(ny * w + nx)
                } }
            }
            found.append(shape)
        }
        return found.sorted { $0.minX < $1.minX }.reduce(into: []) { out, shape in
            if let last = out.last, min(last.maxX, shape.maxX) - max(last.minX, shape.minX) > min(last.width, shape.width) * 0.6 {
                out[out.count - 1] = last.union(shape)
            } else { out.append(shape) }
        }
    }

    /// `true` if almost all of it is one color, like a button or a box to write
    /// in. Tones that are almost the same count as one.
    func isFlat(_ rows: Range<Int>, _ columns: Range<Int>) -> Bool {
        var votes: [Int: Int] = [:], seen = 0
        for y in rows { for x in stride(from: columns.lowerBound, to: columns.upperBound, by: 3) {
            let i = (y * width + x) * 4, (r, g, b) = (Int(bytes[i]) / 8, Int(bytes[i + 1]) / 8, Int(bytes[i + 2]) / 8)
            votes[r << 16 | g << 8 | b, default: 0] += 1
            seen += 1
        } }
        return Double(votes.values.max() ?? 0) > Double(seen) * 0.75
    }

    /// How much of a row is drawn on, from 0 to 1.
    func coverage(row y: Int, _ columns: Range<Int>) -> Double {
        var ink = 0, seen = 0
        for x in stride(from: columns.lowerBound, to: columns.upperBound, by: 2) {
            seen += 1
            if isInk(x, y) { ink += 1 }
        }
        return seen == 0 ? 0 : Double(ink) / Double(seen)
    }

    /// How much of a column is drawn on, from 0 to 1.
    func coverage(column x: Int, _ rows: Range<Int>) -> Double {
        var ink = 0, seen = 0
        for y in stride(from: rows.lowerBound, to: rows.upperBound, by: 2) {
            seen += 1
            if isInk(x, y) { ink += 1 }
        }
        return seen == 0 ? 0 : Double(ink) / Double(seen)
    }
}
