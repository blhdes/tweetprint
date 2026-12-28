import CoreGraphics
import Foundation

nonisolated extension PostParser {
    /// Reads the name on its own. The verified badge (blue, gold or gray), the
    /// company logo next to it and the handle get in the way: they are read as
    /// letters, or make the whole name disappear. None of them has the color
    /// of the name, so only what has it is copied to a clean image. Which badge
    /// it was, if there was one, is told apart by its shape.
    func readName(handle: CGRect, avatar: CGRect?, first seen: String, from margin: CGFloat) throws -> (text: String, box: CGRect, badge: BadgeShape?)? {
        guard let avatar else { return nil }
        // A picture as black as the page seems narrower than it is, and the
        // rest of it would pass for letters. What was read first says where the
        // name starts, unless it's only the logo, further away.
        let height = Int(handle.height), isBeside = margin - avatar.maxX < width * 0.06
        let left = max(Int(avatar.maxX) + 4, isBeside ? Int(margin) - height / 4 : 0)
        // In the timeline the name is on the row of the handle; in the post's
        // own page, on the row above.
        let sameRow = Int(handle.minX) - left > height
        let sample = left..<min(map.width, max(Int(handle.maxX), left + height * 5))
        func used(_ y: Int) -> Bool { y > 0 && y < map.height && sample.contains { map.isInk($0, y) } }

        var bottom = Int(handle.midY), end = 0
        if sameRow {
            while used(bottom), bottom < Int(handle.maxY) + height / 5 { bottom += 1 }
            end = bottom + height / 6
        } else {
            let limit = Int(handle.minY) - height
            while used(bottom), bottom > limit { bottom -= 1 }
            end = bottom
            while !used(bottom), bottom > limit { bottom -= 1 }
            guard bottom > limit else { return nil }
            bottom += 1
        }
        var top = sameRow ? Int(handle.midY) : bottom - 1
        while used(top), bottom - top < height * 8 / 5 { top -= 1 }
        // Letters further right may go higher or lower than the first ones, and
        // the accent of a capital floats above it.
        let rows = max(0, top - height / 3)..<min(map.height, end)

        // Pieces with a gap on each side: letters, the badge, the logo.
        var pieces: [Range<Int>] = [], start: Int?
        for x in left..<map.width {
            if rows.contains(where: { map.isInk(x, $0) }) {
                if start == nil { start = x }
            } else {
                if let start { pieces.append(start..<x) }
                start = nil
                // A gap this wide: what follows is a button.
                if let last = pieces.last, x - last.upperBound > height { break }
            }
        }
        // The ones in the name go with it. They aren't its letters nor its badge.
        let place = CGRect(x: CGFloat(left), y: CGFloat(rows.lowerBound), width: CGFloat((pieces.last?.upperBound ?? left) - left), height: CGFloat(rows.count))
        let emojis = emojis(on: place, size: handle.height).filter { !sameRow || $0.box.maxX < handle.minX }
        pieces.removeAll { piece in emojis.contains { $0.box.minX - 1 < CGFloat(piece.upperBound) && $0.box.maxX + 1 > CGFloat(piece.lowerBound) } }
        let strongest = pieces.joined().lazy.flatMap { x in rows.lazy.map { map.contrast(x, $0) } }.max() ?? 0
        var letters = pieces.filter { piece in
            var ink = 0, strong = 0
            for x in piece { for y in rows where map.isInk(x, y) {
                ink += 1
                if map.contrast(x, y) > strongest * 0.8 { strong += 1 }
            } }
            return Double(strong) > Double(ink) * 0.3
        }
        // A black logo has the color of the name, but it's a full square and it comes
        // after the badge. Without a badge before it, it's a letter: "藤", or a bold "a".
        if letters.count > 1, let last = letters.last, let at = pieces.firstIndex(of: last), pieces[at - 1] != letters[letters.count - 2] {
            let inked = rows.filter { y in last.contains { map.isInk($0, y) } }
            if let y0 = inked.first, let y1 = inked.last {
                let ratio = Double(last.count) / Double(y1 - y0 + 1)
                let full = last.map { map.coverage(column: $0, y0..<y1 + 1) }.reduce(0, +) / Double(last.count)
                if y1 - y0 > (bottom - top) * 3 / 4, (0.8...1.25).contains(ratio), full > 0.68 { letters.removeLast() }
            }
        }
        guard let first = letters.first, let last = letters.last else {
            return emojis.map(\.box).whole.map { (emojis.map(\.text).joined(), $0, nil) }
        }

        let box = CGRect(x: first.lowerBound, y: rows.lowerBound, width: last.upperBound - first.lowerBound, height: rows.count)
        // Vision loses the accent of a first capital now and then ("Angela"),
        // whatever the size, so the name is read in three.
        let readings = try [32, 48, 96].compactMap { size -> String? in
            guard let picture = drawing(of: letters, rows, scale: size / handle.height, margin: size * 0.6) else { return nil }
            let text = cleanName(try read(picture).sorted { $0.box.minX < $1.box.minX }.map(\.text).joined(separator: " "))
            return text.isEmpty ? nil : text
        }
        // Alone and small, a Latin name can pass for Thai. Next to the rest of
        // the screenshot it doesn't.
        let alike = readings.filter { $0.alphabets.isSubset(of: seen.alphabets) }
        var text = Self.best(of: alike.isEmpty ? (seen.isEmpty ? readings : [seen]) : alike)
        // An accent lost in all three may have been there when the whole screenshot was read.
        text = Self.best(of: [text] + [cleanName(seen)].filter { $0.count == text.count && Self.plain($0) == Self.plain(text) })
        // "Íñigo" can pass for Turkish, which has "İ" but no "ñ".
        if text.contains(#/[ñÑ]/#) { text = text.replacing("İ", with: "Í") }
        // The logo of a company can come after it, even a black one that passes for a letter.
        let badge = pieces.lazy.filter { !letters.contains($0) }.compactMap { BadgeShape($0, rows, of: map) }.first
        return text.isEmpty ? nil : (name(text, with: emojis, letters: letters, in: box), emojis.reduce(box) { $0.union($1.box) }, badge)
    }

    /// Before the name, after it, or between two of its words.
    private func name(_ text: String, with emojis: [Emoji], letters: [Range<Int>], in box: CGRect) -> String {
        let ends = [0] + text.indices.filter { text[$0] == " " }.map { text.distance(from: text.startIndex, to: $0) } + [text.count]
        let edges = letters.map { (CGFloat($0.lowerBound), CGFloat($0.upperBound)) } + emojis.map { ($0.letter.lowerBound, $0.letter.upperBound) }
        let placed = emojis.map { emoji in
            let x = emoji.box.midX, (start, end) = (emoji.letter.lowerBound, emoji.letter.upperBound), space = (end - start) * Emoji.space
            let guess = x < box.minX ? 0 : x > box.maxX ? CGFloat(text.count) : (x - box.minX) / box.width * CGFloat(text.count)
            let before = edges.filter { $0.1 <= x }.map(\.1).max(), after = edges.filter { $0.0 >= x }.map(\.0).min()
            return Line.Placed(
                text: emoji.text, place: ends.min { abs(CGFloat($0) - guess) < abs(CGFloat($1) - guess) } ?? text.count,
                hasSpace: (before.map { start - $0 > space } ?? false, after.map { $0 - end > space } ?? false))
        }
        return Line(text: text, box: box).without([], adding: placed).text
    }

    /// Only these pieces of the image, on its plain background.
    private func drawing(of pieces: [Range<Int>], _ rows: Range<Int>, scale: CGFloat, margin: CGFloat) -> CGImage? {
        guard let left = pieces.first?.lowerBound, let right = pieces.last?.upperBound else { return nil }
        let width = CGFloat(right - left) * scale, height = CGFloat(rows.count) * scale
        guard let clean = CGContext(
            data: nil, width: Int(width + margin * 2), height: Int(height + margin * 2), bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        let bg = map.background
        clean.setFillColor(CGColor(red: CGFloat(bg.r) / 255, green: CGFloat(bg.g) / 255, blue: CGFloat(bg.b) / 255, alpha: 1))
        clean.fill(CGRect(x: 0, y: 0, width: clean.width, height: clean.height))
        clean.interpolationQuality = .high
        for piece in pieces {
            guard let letter = image.cropping(to: CGRect(x: piece.lowerBound, y: rows.lowerBound, width: piece.count, height: rows.count)) else { continue }
            clean.draw(letter, in: CGRect(x: margin + CGFloat(piece.lowerBound - left) * scale, y: margin, width: CGFloat(piece.count) * scale, height: height))
        }
        return clean.makeImage()
    }

    private static func plain(_ text: String) -> String { text.folding(options: .diacriticInsensitive, locale: nil) }

    /// The reading that repeats most, not counting accents; among those, the
    /// one with more accents: Vision drops them but hardly ever makes one up.
    private static func best(of readings: [String]) -> String {
        func times(_ test: (String) -> Bool) -> Int { readings.count(where: test) }
        func accents(_ text: String) -> Int { zip(text, plain(text)).count { $0 != $1 } }
        return readings.enumerated().max { a, b in
            let (x, y) = (a.element, b.element)
            let rank = { (t: String) in (times { plain($0) == plain(t) }, accents(t), times { $0 == t }) }
            return rank(x) == rank(y) ? a.offset > b.offset : rank(x) < rank(y)
        }?.element ?? ""
    }
}

nonisolated private extension String {
    /// Which ones its letters belong to, by their place in Unicode.
    var alphabets: Set<Int> {
        Set(unicodeScalars.filter(\.properties.isAlphabetic).map { scalar in
            switch scalar.value {
            case ..<0x250, 0x1E00..<0x1F00: 0 // Latin
            case 0x3000..<0xA000, 0xF900..<0xFB00, 0xFF00..<0xFFF0: 1 // Japanese and Chinese
            default: Int(scalar.value >> 8) + 2
            }
        })
    }
}
