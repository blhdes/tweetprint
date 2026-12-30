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

    /// Something small drawn by the app itself, to compare it with a screenshot.
    init(bytes: [UInt8], width: Int, height: Int, background: (r: Int, g: Int, b: Int)) {
        (self.bytes, self.width, self.height, self.background) = (bytes, width, height, background)
    }

    /// The same pixels over another background. Instagram's photos go from edge to edge,
    /// so the most common color down the left can be a photo's.
    func over(_ background: (r: Int, g: Int, b: Int)) -> PixelMap { PixelMap(bytes: bytes, width: width, height: height, background: background) }

    /// The colors down the left edge that can be a page: almost white or almost black, the
    /// most common first.
    var pages: [(r: Int, g: Int, b: Int)] {
        var votes: [Int: Int] = [:]
        for y in 0..<height {
            let i = (y * width + 2) * 4, (r, g, b) = (Int(bytes[i]), Int(bytes[i + 1]), Int(bytes[i + 2]))
            guard max(r, g, b) - min(r, g, b) < 14, r + g + b > 735 || r + g + b < 75 else { continue }
            votes[r << 16 | g << 8 | b, default: 0] += 1
        }
        return votes.filter { $0.value > height / 25 }.sorted { $0.value > $1.value }.prefix(3).map { ($0.key >> 16 & 255, $0.key >> 8 & 255, $0.key & 255) }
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

    /// `true` if this pixel has the color of a verified badge. The gold one goes from
    /// yellow to brown. The gray one is a bluish gray, darker or lighter than the "@".
    func isBadge(_ badge: Badge, _ x: Int, _ y: Int) -> Bool {
        let i = (y * width + x) * 4
        let (r, g, b) = (Int(bytes[i]), Int(bytes[i + 1]), Int(bytes[i + 2]))
        return switch badge {
        case .blue: b > 180 && b - r > 100
        case .business: r > 170 && r - b > 90 && g > 100
        case .government: abs(r - 130) < 30 && abs(g - 154) < 30 && abs(b - 171) < 30
        }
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
    func strips(of rows: Range<Int>? = nil) -> [Range<Int>] {
        let height = min(height, rows?.upperBound ?? height)
        // The line that joins the posts of a thread doesn't count as drawn.
        let blank = (0..<height).map { y in
            var ink = 0
            for x in 0..<width where isInk(x, y) { ink += 1; if ink > width / 150 { return false } }
            return true
        }
        var out: [Range<Int>] = [], start = max(0, rows?.lowerBound ?? 0)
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

    /// Everything drawn in this box, each thing apart, from left to right. What only
    /// comes in from outside is left out: the tail of a letter from the row above.
    func drawings(in box: CGRect) -> [CGRect] {
        let rows = span(box.minY, box.maxY, within: 0..<height), columns = span(box.minX, box.maxX, within: 0..<width)
        let (w, h) = (columns.count, rows.count)
        guard w > 0, h > 0 else { return [] }
        var left = (0..<w * h).map { isInk(columns.lowerBound + $0 % w, rows.lowerBound + $0 / w) }, found: [CGRect] = []
        for first in left.indices where left[first] {
            left[first] = false
            var pending = [first], (x0, x1, y0, y1) = (w, 0, h, 0)
            while let i = pending.popLast() {
                let (x, y) = (i % w, i / w)
                (x0, x1, y0, y1) = (min(x0, x), max(x1, x), min(y0, y), max(y1, y))
                for ny in max(0, y - 1)...min(h - 1, y + 1) { for nx in max(0, x - 1)...min(w - 1, x + 1) where left[ny * w + nx] {
                    left[ny * w + nx] = false
                    pending.append(ny * w + nx)
                } }
            }
            if y0 == 0 && y1 < h / 4 || y1 == h - 1 && y0 > h * 3 / 4 { continue }
            found.append(CGRect(x: columns.lowerBound + x0, y: rows.lowerBound + y0, width: x1 - x0 + 1, height: y1 - y0 + 1))
        }
        return found.sorted { $0.minX < $1.minX }
    }

    /// What's in this box made small: `side` by `side` dots, each with its red, green and blue.
    func dots(in box: CGRect, side: Int) -> [UInt8] {
        let (x0, y0, w, h) = (Int(box.minX), Int(box.minY), Int(box.width), Int(box.height))
        var out = [UInt8](repeating: 0, count: side * side * 3)
        guard w > 0, h > 0, x0 >= 0, y0 >= 0, x0 + w <= width, y0 + h <= height else { return out }
        for row in 0..<side { for column in 0..<side {
            // Of each dot, the pixels it covers, and as much of each as it covers.
            let (top, bottom) = (Double(row * h) / Double(side), Double((row + 1) * h) / Double(side))
            let (left, right) = (Double(column * w) / Double(side), Double((column + 1) * w) / Double(side))
            var sum = (0.0, 0.0, 0.0), all = 0.0
            for y in Int(top)..<min(h, Int(bottom.rounded(.up))) { for x in Int(left)..<min(w, Int(right.rounded(.up))) {
                let part = (min(bottom, Double(y + 1)) - max(top, Double(y))) * (min(right, Double(x + 1)) - max(left, Double(x)))
                let i = ((y0 + y) * width + x0 + x) * 4
                sum = (sum.0 + part * Double(bytes[i]), sum.1 + part * Double(bytes[i + 1]), sum.2 + part * Double(bytes[i + 2]))
                all += part
            } }
            let i = (row * side + column) * 3
            guard all > 0 else { continue }
            (out[i], out[i + 1], out[i + 2]) = (UInt8(sum.0 / all), UInt8(sum.1 / all), UInt8(sum.2 / all))
        } }
        return out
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
