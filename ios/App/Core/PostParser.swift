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
            reading.avatarBox = box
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
            reading.photoBox = photo.insetBy(dx: inset, dy: inset)
            reading.kept.append(photo)
        }
        reading.isPost = isPost(author, reading)
        return reading
    }

    /// A chat or a channel page can also have a picture, a name and an "@".
    /// Only a post says when: next to the handle, or under the text.
    private func isPost(_ author: Author, _ reading: Reading) -> Bool {
        guard author.avatar != nil, !reading.name.isEmpty, !reading.text.isEmpty || reading.photo != nil,
              author.after.count(where: \.isLetter) <= 14 else { return false }
        return author.after.contains(where: \.isNumber) || lines.contains { $0.box.minY > author.bottom && isDate($0.text) }
    }

    /// "18:42 · 23 dic 2026", in any language: a time, and a year or a dot.
    private func isDate(_ text: String) -> Bool {
        text.count < 80 && text.contains(#/\b\d{1,2}[:.]\d{2}\b/#) && text.contains(#/\b20\d\d\b|20\d\d年|[·•・]/#)
    }

    // MARK: Author

    private struct Author {
        var name: String
        var handle: String
        var avatar: CGRect?
        /// Where the author's lines end and the text may start.
        var bottom: CGFloat
        var boxes: [CGRect]
        /// What follows the handle: "· 2 h".
        var after = ""
    }

    /// The first "@handle" with a round picture on its left. Mentions inside
    /// the text have none, so they never pass for the author.
    private func findAuthor() throws -> Author? {
        let candidates = lines.compactMap { line -> (author: Author, handle: CGRect)? in
            guard let match = line.text.firstMatch(of: Self.handle) else { return nil }
            let place = line.handle ?? line.box
            let after = String(line.text[match.range.upperBound...])
            let handle = String(match.1)
            let before = String(line.text[..<match.range.lowerBound])
            if before.count(where: \.isLetter) > 0 {
                // One line, as in the timeline: "Name @handle · 2 h".
                return (Author(name: cleanName(before), handle: handle, avatar: avatar(leftOf: line.box, from: line.box), bottom: line.box.maxY, boxes: [line.box], after: after), place)
            }
            // Two lines, as in the post's own page: the name sits right above.
            let above = lines.last {
                $0.box.maxY <= line.box.midY && line.box.minY - $0.box.maxY < line.box.height * 1.2
                    && abs($0.box.minX - line.box.minX) < width * 0.05
            }
            let boxes = [above.map { hasBadge($0) ? beforeLastWord($0) : $0.box }, line.box].compactMap { $0 }
            return (Author(name: above.map(nameWithoutBadge) ?? "", handle: handle, avatar: avatar(leftOf: line.box, from: above?.box ?? line.box), bottom: line.box.maxY, boxes: boxes, after: after), place)
        }
        guard let found = candidates.first(where: { $0.author.avatar != nil }) ?? candidates.first else { return nil }
        var author = found.author
        if let name = try readName(handle: found.handle, avatar: author.avatar) {
            author.name = name.text
            author.boxes = [name.box, found.handle]
        }
        return author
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

    func cleanName(_ raw: String) -> String {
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
    func findPhoto(below top: CGFloat) -> CGRect? {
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
        if isDate(text) { return true }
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
