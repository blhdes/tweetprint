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

        // The background is the most common color down the left edge,
        // where posts never have anything.
        var votes: [Int: Int] = [:]
        let x = max(2, w / 130)
        for y in stride(from: h / 10, to: h * 9 / 10, by: 3) {
            let i = (y * w + x) * 4
            votes[Int(bytes[i]) << 16 | Int(bytes[i + 1]) << 8 | Int(bytes[i + 2]), default: 0] += 1
        }
        let top = votes.max { $0.value < $1.value }?.key ?? 0xFFFFFF
        background = (top >> 16 & 255, top >> 8 & 255, top & 255)
    }

    /// `true` if something is drawn at this pixel.
    func isInk(_ x: Int, _ y: Int) -> Bool {
        let i = (y * width + x) * 4
        return max(abs(Int(bytes[i]) - background.r), abs(Int(bytes[i + 1]) - background.g), abs(Int(bytes[i + 2]) - background.b)) > 14
    }

    /// `true` if what is drawn in this box has color, unlike black or white text.
    func isColorful(_ box: CGRect) -> Bool {
        var ink = 0, colored = 0
        for y in max(0, Int(box.minY))..<min(height, Int(box.maxY)) {
            for x in max(0, Int(box.minX))..<min(width, Int(box.maxX)) where isInk(x, y) {
                let i = (y * width + x) * 4
                let rgb = [bytes[i], bytes[i + 1], bytes[i + 2]].map(Int.init)
                ink += 1
                if rgb.max()! - rgb.min()! > 70 { colored += 1 }
            }
        }
        return ink > 0 && Double(colored) / Double(ink) > 0.5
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
