import CoreGraphics
import Foundation

/// Tells the parts of a post apart by where they are.
nonisolated struct PostParser {
    typealias Line = ScreenshotReader.Line

    let image: CGImage
    let map: PixelMap
    let lines: [Line]
    /// Reads a small drawing of the name.
    let read: (CGImage) throws -> [Line]

    static var handle: Regex<(Substring, Substring)> { #/@\s?([A-Za-z0-9_]{1,15})/# }
    private var width: CGFloat { CGFloat(map.width) }

    func parse() throws -> Reading {
        var reading = Reading()
        let bg = map.background
        reading.background = CGColor(red: CGFloat(bg.r) / 255, green: CGFloat(bg.g) / 255, blue: CGFloat(bg.b) / 255, alpha: 1)

        guard let author = try findAuthor() else {
            // Not a post: keep all the text.
            reading.text = LinkCleaner.clean(join(rows(lines)))
            reading.kept = lines.map(\.box)
            return reading
        }
        reading.name = author.name
        reading.handle = author.handle
        reading.kept = author.boxes
        if let box = author.avatar {
            reading.avatar = image.cropping(to: box)
            reading.kept.append(box)
        }

        let photo = findPhoto(below: author.bottom)
        let body = bodyRows(below: author.bottom, photo: photo)
        reading.text = LinkCleaner.clean(join(body))
        // Links fade away with the rest.
        for (i, row) in body.enumerated() {
            let endsInLink = LinkCleaner.isLink(row.text.lastWord)
            let isRestOfLink = i > 0 && LinkCleaner.isLink(body[i - 1].text.lastWord) && !row.text.contains(" ")
            if isRestOfLink || (endsInLink && row.lastWord == nil) { continue }
            reading.kept.append(endsInLink ? beforeLastWord(row) : row.box)
        }
        if let photo {
            // Trims the round corners, which hold a bit of background.
            let inset = (width * 0.012).rounded()
            reading.photo = image.cropping(to: photo.insetBy(dx: inset, dy: inset))
            reading.kept.append(photo)
        }
        return reading
    }

    // MARK: Author

    private struct Author {
        var name: String
        var handle: String
        var avatar: CGRect?
        /// Where the author's lines end and the text may start.
        var bottom: CGFloat
        var boxes: [CGRect]
    }

    /// The first "@handle" with a round picture on its left. Mentions inside
    /// the text have none, so they never pass for the author.
    private func findAuthor() throws -> Author? {
        let candidates = lines.compactMap { line -> (author: Author, handle: CGRect)? in
            guard let match = line.text.firstMatch(of: Self.handle) else { return nil }
            let place = line.handle ?? line.box
            let handle = String(match.1)
            let before = String(line.text[..<match.range.lowerBound])
            if before.count(where: \.isLetter) > 0 {
                // One line, as in the timeline: "Name @handle · 2 h".
                return (Author(name: cleanName(before), handle: handle, avatar: avatar(leftOf: line.box, from: line.box), bottom: line.box.maxY, boxes: [line.box]), place)
            }
            // Two lines, as in the post's own page: the name sits right above.
            let above = lines.last {
                $0.box.maxY <= line.box.midY && line.box.minY - $0.box.maxY < line.box.height * 1.2
                    && abs($0.box.minX - line.box.minX) < width * 0.05
            }
            let boxes = [above.map { hasBadge($0) ? beforeLastWord($0) : $0.box }, line.box].compactMap { $0 }
            return (Author(name: above.map(nameWithoutBadge) ?? "", handle: handle, avatar: avatar(leftOf: line.box, from: above?.box ?? line.box), bottom: line.box.maxY, boxes: boxes), place)
        }
        guard let found = candidates.first(where: { $0.author.avatar != nil }) ?? candidates.first else { return nil }
        var author = found.author
        if let name = try readName(handle: found.handle, avatar: author.avatar) {
            author.name = name.text
            author.boxes = [name.box, found.handle]
        }
        return author
    }

    /// Reads the name on its own. The verified badge (blue, gold or gray), the
    /// company logo next to it and the handle get in the way: they are read as
    /// letters, or make the whole name disappear. None of them has the color
    /// of the name, so only what has it is copied to a clean image.
    private func readName(handle: CGRect, avatar: CGRect?) throws -> (text: String, box: CGRect)? {
        guard let avatar else { return nil }
        let height = Int(handle.height), left = Int(avatar.maxX) + 4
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
        let strongest = pieces.joined().lazy.flatMap { x in rows.lazy.map { map.contrast(x, $0) } }.max() ?? 0
        var letters = pieces.filter { piece in
            var ink = 0, strong = 0
            for x in piece { for y in rows where map.isInk(x, y) {
                ink += 1
                if map.contrast(x, y) > strongest * 0.8 { strong += 1 }
            } }
            return Double(strong) > Double(ink) * 0.3
        }
        // A black logo has the color of the name, but no letter is a full square.
        if letters.count > 1, let last = letters.last {
            let inked = rows.filter { y in last.contains { map.isInk($0, y) } }
            if let y0 = inked.first, let y1 = inked.last {
                let ratio = Double(last.count) / Double(y1 - y0 + 1)
                let full = last.map { map.coverage(column: $0, y0..<y1 + 1) }.reduce(0, +) / Double(last.count)
                if y1 - y0 > (bottom - top) * 3 / 4, (0.8...1.25).contains(ratio), full > 0.68 { letters.removeLast() }
            }
        }
        guard let first = letters.first, let last = letters.last else { return nil }

        let box = CGRect(x: first.lowerBound, y: rows.lowerBound, width: last.upperBound - first.lowerBound, height: rows.count)
        // Vision loses the accent of a first capital now and then ("Angela"),
        // whatever the size, so the name is read in three.
        let readings = try [32, 48, 96].compactMap { size -> String? in
            guard let picture = drawing(of: letters, rows, scale: size / handle.height, margin: size * 0.6) else { return nil }
            let text = cleanName(try read(picture).sorted { $0.box.minX < $1.box.minX }.map(\.text).joined(separator: " "))
            return text.isEmpty ? nil : text
        }
        var text = Self.best(of: readings)
        // "Íñigo" can pass for Turkish, which has "İ" but no "ñ".
        if text.contains(#/[ñÑ]/#) { text = text.replacing("İ", with: "Í") }
        return text.isEmpty ? nil : (text, box)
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

    /// The reading that repeats most, not counting accents; among those, the
    /// one with more accents: Vision drops them but hardly ever makes one up.
    static func best(of readings: [String]) -> String {
        func plain(_ text: String) -> String { text.folding(options: .diacriticInsensitive, locale: nil) }
        func times(_ test: (String) -> Bool) -> Int { readings.count(where: test) }
        func accents(_ text: String) -> Int { zip(text, plain(text)).count { $0 != $1 } }
        return readings.enumerated().max { a, b in
            let (x, y) = (a.element, b.element)
            let rank = { (t: String) in (times { plain($0) == plain(t) }, accents(t), times { $0 == t }) }
            return rank(x) == rank(y) ? a.offset > b.offset : rank(x) < rank(y)
        }?.element ?? ""
    }

    /// The verified badge is read as a stray letter ("v", "•"). It has color
    /// and the name doesn't, so "Henry V" keeps its V.
    private func nameWithoutBadge(_ line: Line) -> String {
        guard hasBadge(line), let space = line.text.lastIndex(of: " ") else { return cleanName(line.text) }
        return cleanName(String(line.text[..<space]))
    }

    private func hasBadge(_ line: Line) -> Bool {
        guard let last = line.lastWord else { return false }
        return line.text.lastWord.count <= 2 && map.isColorful(last)
    }

    private func beforeLastWord(_ line: Line) -> CGRect {
        guard let last = line.lastWord else { return line.box }
        return CGRect(x: line.box.minX, y: line.box.minY, width: max(0, last.minX - line.box.minX - 8), height: line.box.height)
    }

    private func cleanName(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "•·●©®✓✔°*")))
    }

    private func avatar(leftOf handle: CGRect, from top: CGRect) -> CGRect? {
        let right = Int(min(handle.minX, top.minX)) - 4
        guard right > map.width / 25 else { return nil }
        let columns = 0..<right
        func used(_ y: Int) -> Bool { y >= 0 && y < map.height && columns.contains { map.isInk($0, y) } }

        var y0 = Int(top.midY)
        guard used(y0) else { return nil }
        var y1 = y0
        while used(y0 - 1) { y0 -= 1 }
        while used(y1 + 1) { y1 += 1 }
        // A thread draws a line under the picture: measure it on its top part.
        let sample = y0...min(y1, y0 + map.width / 6)
        let inked = columns.filter { x in sample.contains { map.isInk(x, $0) } }
        guard let x0 = inked.first, let x1 = inked.last else { return nil }
        let side = min(x1 - x0, y1 - y0) + 1
        guard side < map.width / 5 else { return nil }
        // A white picture on a white page has no visible edge: use the place
        // X gives it, from the margin to just before the name.
        let margin = Int(width * 0.04), room = min(Int(width * 0.1), right - margin)
        if side < room * 4 / 5 {
            let middle = handle == top ? Int(top.minY) + room * 2 / 5 : Int((top.minY + handle.maxY) / 2)
            return CGRect(x: margin, y: max(0, middle - room / 2), width: room, height: room)
        }
        return CGRect(x: x0, y: y0, width: side, height: side)
    }

    // MARK: Photo

    /// The first tall stretch where most of each row is drawn on.
    /// Text never fills a row like that.
    private func findPhoto(below top: CGFloat) -> CGRect? {
        let columns = map.width / 12..<map.width * 11 / 12
        let minimum = map.width / 8, bridge = map.width / 40
        var start: Int?, last = 0
        func finish() -> CGRect? {
            guard let start, last - start > minimum else { return nil }
            let rows = start..<last
            let inked = stride(from: 0, to: map.width, by: 1).filter { map.coverage(column: $0, rows) > 0.3 }
            guard let x0 = inked.first, let x1 = inked.last, x1 - x0 > map.width / 3 else { return nil }
            return CGRect(x: x0, y: start, width: x1 - x0 + 1, height: last - start + 1)
        }
        for y in Int(top)..<map.height {
            if map.coverage(row: y, columns) > 0.6 {
                if start == nil { start = y }
                last = y
            } else if start != nil, y - last > bridge {
                if let photo = finish() { return photo }
                start = nil
            }
        }
        return finish()
    }

    // MARK: Text

    private func bodyRows(below top: CGFloat, photo: CGRect?) -> [Line] {
        let below = lines.filter { line in
            line.box.midY > top + line.box.height * 0.3 && !(photo?.insetBy(dx: 0, dy: -4).contains(CGPoint(x: line.box.midX, y: line.box.midY)) ?? false)
        }
        var body: [Line] = []
        for row in rows(below) {
            if let previous = body.last {
                // Far below the last line, with no photo in between: something else.
                let gap = row.box.minY - previous.box.maxY
                let crossesPhoto = photo.map { $0.minY > previous.box.midY && $0.maxY < row.box.midY } ?? false
                if crossesPhoto || gap > previous.box.height * 3.5 { break }
            }
            if isFooter(row, after: body.last) { break }
            body.append(row)
        }
        return body
    }

    private func isFooter(_ row: Line, after previous: Line?) -> Bool {
        let text = row.text
        // "18:42 · 23 dic 2026", in any language: a time, and a year or a dot.
        if text.count < 80, text.contains(#/\b\d{1,2}[:.]\d{2}\b/#), text.contains(#/\b20\d\d\b|20\d\d年|[·•・]/#) { return true }
        // Only counters: "312  1,2 mil  9.871".
        let leftovers = text.replacing(#/[\d.,]+\s?(mil|mill|Mio|K|k|M|B|万|亿)?\b/#, with: "")
        let numbers = text.matches(of: #/\d[\d.,]*/#).count
        if numbers > 0, leftovers.count(where: \.isLetter) <= 1, numbers > 1 || (previous.map { row.box.minY - $0.box.maxY > $0.box.height } ?? false) { return true }
        // Buttons X puts under the text, in English and Spanish.
        let start = text.lowercased()
        if ["translate post", "translate from", "traducir post", "traducido", "translated from", "show more", "mostrar más", "ver traducción", "show translation"].contains(where: start.hasPrefix) { return true }
        // Someone else's reply.
        return text.contains(#/@\s?[A-Za-z0-9_]{2,15}/#) && avatar(leftOf: row.box, from: row.box) != nil
    }

    /// Joins pieces that sit on the same row (an emoji can split a line in two).
    private func rows(_ lines: [Line]) -> [Line] {
        var out: [Line] = []
        for line in lines.sorted(by: { $0.box.midY < $1.box.midY }) {
            if let last = out.last, abs(last.box.midY - line.box.midY) < min(last.box.height, line.box.height) * 0.5 {
                let pair = [last, line].sorted { $0.box.minX < $1.box.minX }
                out[out.count - 1] = Line(text: pair[0].text + " " + pair[1].text, box: last.box.union(line.box))
            } else {
                out.append(line)
            }
        }
        return out
    }

    /// A long link wraps onto the next row and ends in "…", sometimes read as
    /// a single dot. Then its color gives it away.
    private func isRestOfLink(_ row: Line) -> Bool {
        let word = row.text.firstWord
        if word.hasSuffix("…") || word.hasSuffix("...") { return true }
        return word == row.text && !word.hasPrefix("#") && !word.hasPrefix("@") && map.isColorful(row.box)
    }

    /// Rebuilds the paragraphs: a wrapped line continues the sentence, a big
    /// gap is a blank line, and a line cut short on purpose stays cut.
    private func join(_ rows: [Line]) -> String {
        guard var out = rows.first?.text, let longest = rows.map(\.box.maxX).max() else { return "" }
        // In a whole iPhone screenshot the text always wraps at the same place.
        // In a cut one, the longest line shows where.
        let edge = map.height * 2 > map.width * 3 ? width * 0.95 : min(longest, width * 0.93)
        let steps = zip(rows, rows.dropFirst()).map { $1.box.midY - $0.box.midY }
        let step = steps.min() ?? 0
        for (previous, row) in zip(rows, rows.dropFirst()) {
            if row.box.midY - previous.box.midY > step * 1.5 {
                out += "\n\n" + row.text
                continue
            }
            if LinkCleaner.isLink(previous.text.lastWord), isRestOfLink(row) {
                out += row.text
                continue
            }
            if row.text.firstMatch(of: #/^(\d{1,2}[.)]|[-–•·])\s/#) != nil {
                out += "\n" + row.text
                continue
            }
            // Would the next word have fitted? Then the author broke the line.
            let letter = previous.box.width / CGFloat(max(previous.text.count, 1))
            let word = CGFloat(row.text.prefix { !$0.isWhitespace }.count + 1) * letter
            let cut = previous.box.maxX + word < edge - letter * 2
            out += (cut ? "\n" : " ") + row.text
        }
        return out
    }
}

nonisolated private extension String {
    var firstWord: String { String(prefix { !$0.isWhitespace }) }
    var lastWord: String { String(reversed().prefix { !$0.isWhitespace }.reversed()) }
}
