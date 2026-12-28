import CoreText
import Foundation
import Synchronization

/// The iPhone's own emojis, made small, to know which one is in a screenshot. X uses the
/// same ones, so the right one is almost the same drawing and any other isn't.
nonisolated final class EmojiAtlas: Sendable {
    struct Match {
        let emoji: String
        /// How far from the iPhone's own, from 0 to 1.
        let distance: Double
        /// How wide the letter it's drawn in is, and how far from its left edge the drawing starts.
        let letter: CGFloat, margin: CGFloat
    }

    private struct Drawing {
        let emoji: String
        /// What's drawn, with the letter as 1.
        let box: CGRect
        /// It, made this small.
        let dots: [UInt8]
    }

    /// Few dots to look for it among all of them, and many to tell the closest ones apart.
    private static let few = 16, many = 32
    /// How big they're drawn. Under 52 iOS keeps all of them in memory, and the share menu
    /// gets very little.
    private static let letter: CGFloat = 64
    /// Further than this it's something else.
    private static let most = 0.11
    private let background: (r: Int, g: Int, b: Int)
    private let all: [Drawing]
    /// The same ones with another color of skin, or a mix of two. They're as many as the
    /// others, so they're only drawn once one is needed.
    private let toned = Mutex<[Drawing]?>(nil)

    /// Drawing them takes about half a second, so it's done once for each background.
    static func over(_ background: (r: Int, g: Int, b: Int)) -> EmojiAtlas {
        known.withLock { known in
            let key = background.r << 16 | background.g << 8 | background.b
            if let atlas = known[key] { return atlas }
            // Only white, black and X's dark blue repeat: more than that would only take up room.
            if known.count > 3 { known = [:] }
            let atlas = EmojiAtlas(over: background)
            known[key] = atlas
            return atlas
        }
    }
    private static let known = Mutex<[Int: EmojiAtlas]>([:])

    private init(over background: (r: Int, g: Int, b: Int)) {
        self.background = background
        all = Self.list.compactMap { line in line.first.flatMap { emoji in Self.draw(emoji, over: background) } }
    }

    /// Unicode's list, each one with its colors of skin on the same line.
    private static let list: [[String]] = {
        do {
            guard let file = Bundle.main.url(forResource: "Emojis", withExtension: "txt") else { throw CocoaError(.fileNoSuchFile) }
            return try String(contentsOf: file, encoding: .utf8).split(separator: "\n").map { $0.split(separator: " ").map(String.init) }
        } catch {
            print("EmojiAtlas: the list of emojis can't be read, so none will be: \(error)")
            return []
        }
    }()

    /// Nil if this iPhone doesn't have it: it's newer than its iOS.
    private static func draw(_ emoji: String, dots: Int = few, over background: (r: Int, g: Int, b: Int)) -> Drawing? {
        let font = CTFontCreateWithName("AppleColorEmoji" as CFString, letter, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: emoji, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]))
        guard CTLineGetTypographicBounds(line, nil, nil, nil) < letter * 1.3, isWhole(line) else { return nil }
        let side = Int(letter * 1.5), start = letter * 0.2
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.setFillColor(PixelMap.color(background))
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))
            context.textPosition = CGPoint(x: start, y: letter * 0.4)
            CTLineDraw(line, context)
            return true
        }
        let map = PixelMap(bytes: bytes, width: side, height: side, background: background)
        // Some have a speck beside them that can hardly be seen.
        guard drawn, let box = map.drawings(in: CGRect(x: 0, y: 0, width: side, height: side)).filter({ $0.width * $0.height > letter / 6 }).whole else { return nil }
        return Drawing(
            emoji: emoji, box: CGRect(x: (box.minX - start) / letter, y: 0, width: box.width / letter, height: box.height / letter),
            dots: map.dots(in: box, side: dots))
    }

    /// `false` if it's written with another font: one that this iPhone doesn't have
    /// comes out as an empty square, and many things look like a square.
    private static func isWhole(_ line: CTLine) -> Bool {
        (CTLineGetGlyphRuns(line) as? [CTRun] ?? []).allSatisfy { run in
            guard let font = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] else { return false }
            return (CTFontCopyPostScriptName(font as! CTFont) as String).contains("AppleColorEmoji")
        }
    }

    /// The one that's in this box, or nil if it's something else.
    func match(_ box: CGRect, in map: PixelMap) -> Match? {
        let few = map.dots(in: box, side: Self.few)
        var near = nearest(to: few, box, among: all)
        // A hand with its color of skin is far from the yellow one.
        if near.first.map({ $0.distance > 0.03 }) ?? true, Self.isWarm(few) {
            let toned = toned.withLock { toned in
                if let toned { return toned }
                let drawn = Self.list.flatMap { $0.dropFirst() }.compactMap { Self.draw($0, over: background) }
                toned = drawn
                return drawn
            }
            near = (near + nearest(to: few, box, among: toned)).sorted { $0.distance < $1.distance }
        } else if let first = near.first?.drawing.emoji, let group = Self.list.first(where: { $0[0] == first }), group.count > 1 {
            // Someone small, almost all clothes, looks like the yellow one.
            near = (near + nearest(to: few, box, among: group.dropFirst().compactMap { Self.draw($0, over: background) })).sorted { $0.distance < $1.distance }
        }
        guard let first = near.first, first.distance < Self.most else { return nil }
        // 😦 and 😧 are the same but for their eyebrows. Between two that are just the
        // same, the first in Unicode's list.
        let many = map.dots(in: box, side: Self.many)
        let close = near.filter { $0.distance < first.distance + 0.025 }.prefix(60)
            .compactMap { Self.draw($0.drawing.emoji, dots: Self.many, over: background) }
            .map { (drawing: $0, distance: Self.distance(many, $0.dots)) }
            .sorted { $0.distance < $1.distance }.prefix(12)
        // The edge of what's drawn can fall one pixel in or out, on each side.
        let shifted = (0..<81).map { edges in
            let (left, right, top, bottom) = (CGFloat(edges % 3 - 1), CGFloat(edges / 3 % 3 - 1), CGFloat(edges / 9 % 3 - 1), CGFloat(edges / 27 - 1))
            return map.dots(in: CGRect(x: box.minX - left, y: box.minY - top, width: box.width + left + right, height: box.height + top + bottom), side: Self.many)
        }
        let fitted = close.map { near in (drawing: near.drawing, distance: shifted.map { Self.distance($0, near.drawing.dots) }.min() ?? near.distance) }
        guard let best = fitted.min(by: { $0.distance < $1.distance }) else { return nil }
        let letter = min(box.width / best.drawing.box.width, box.height / best.drawing.box.height)
        return Match(emoji: best.drawing.emoji, distance: best.distance, letter: letter, margin: best.drawing.box.minX * letter)
    }

    private func nearest(to dots: [UInt8], _ box: CGRect, among drawings: [Drawing]) -> [(drawing: Drawing, distance: Double)] {
        var found: [(drawing: Drawing, distance: Double)] = [], limit = Self.most
        for drawing in drawings {
            // As wide and as tall: one pixel more or less on each side.
            let (across, down) = (box.width / drawing.box.width, box.height / drawing.box.height)
            guard abs(across - down) < max(across, down) * 0.1 else { continue }
            let distance = Self.distance(dots, drawing.dots, upTo: limit)
            guard distance < limit else { continue }
            found.append((drawing, distance))
            limit = min(limit, distance + 0.025)
        }
        return found.sorted { $0.distance < $1.distance }
    }

    /// It stops counting once it's further than `limit`.
    private static func distance(_ a: [UInt8], _ b: [UInt8], upTo limit: Double = 1) -> Double {
        let most = Int(limit * Double(a.count * 255))
        var sum = 0, i = 0
        while i < a.count, sum < most {
            let end = min(i + 48, a.count)
            while i < end { sum += abs(Int(a[i]) - Int(b[i])); i += 1 }
        }
        return Double(sum) / Double(a.count * 255)
    }

    /// More red than blue, like any skin.
    private static func isWarm(_ dots: [UInt8]) -> Bool {
        var (red, blue) = (0, 0)
        for i in stride(from: 0, to: dots.count, by: 3) where dots[i] > dots[i + 2] { (red, blue) = (red + Int(dots[i]), blue + Int(dots[i + 2])) }
        return red - blue > dots.count
    }
}

nonisolated extension [CGRect] {
    /// All of them in one, or nil if there are none.
    var whole: CGRect? { isEmpty ? nil : reduce(.null) { $0.union($1) } }
}
