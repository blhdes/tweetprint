import CoreGraphics
import Foundation

/// Who wrote it: the "@", the name and the round picture.
nonisolated extension PostParser {
    struct Author {
        var name: String
        var handle: String
        var avatar: CGRect?
        /// Where the author's lines end and the text may start.
        var bottom: CGFloat
        var boxes: [CGRect]
        /// What follows the handle: "· 2 h".
        var after = ""
        var badge: BadgeShape?
    }

    /// The first "@handle" with a round picture on its left. Mentions inside
    /// the text have none, so they never pass for the author.
    func findAuthor() throws -> Author? {
        // The post's own page: it has a title, and the whole date in gray.
        let isPage = lines.contains { isTitle($0) || Self.isDate($0.text) && isGray($0) }
        let candidates = lines.map { besideName(isPage ? withAt($0) : $0) }.compactMap { line -> (author: Author, handle: CGRect, isMain: Bool)? in
            guard let match = line.text.firstMatch(of: Self.handle) else { return nil }
            let place = line.handle ?? line.box
            let after = String(line.text[match.range.upperBound...])
            let handle = String(match.1)
            let before = String(line.text[..<match.range.lowerBound])
            if before.count(where: \.isLetter) > 0 {
                // "Replying to @example" is gray, and names never are.
                if map.isGray(CGRect(x: line.box.minX, y: line.box.minY, width: max(0, place.minX - line.box.minX), height: line.box.height)) { return nil }
                // One line, as in the timeline: "Name @handle · 2 h".
                return (Author(name: cleanName(before), handle: handle, avatar: avatar(leftOf: line.box, from: line.box)?.box, bottom: line.box.maxY, boxes: [line.box], after: after), place, false)
            }
            // Two lines, as in the post's own page: the name sits right above.
            let above = lines.last {
                $0.box.maxY <= line.box.midY && line.box.minY - $0.box.maxY < line.box.height * 1.2
                    && abs($0.box.minX - line.box.minX) < width * 0.05
            }
            let boxes = [above.map { hasBadge($0) ? beforeLastWord($0) : $0.box }, line.box].compactMap { $0 }
            return (Author(name: above.map(nameWithoutBadge) ?? "", handle: handle, avatar: avatar(leftOf: line.box, from: above?.box ?? line.box)?.box, bottom: line.box.maxY, boxes: boxes, after: after), place, isPage && above != nil)
        }
        // The page of an answer starts with the post it answers, in one line.
        let pictured = candidates.filter { $0.author.avatar != nil }
        guard let found = pictured.first(where: \.isMain) ?? pictured.first ?? candidates.first else { return nil }
        var author = found.author
        author.handle = try wholeHandle(author, at: found.handle)
        if let name = try readName(handle: found.handle, avatar: author.avatar, first: author.name, from: author.boxes.map(\.minX).min() ?? 0) {
            author.name = name.text
            author.boxes = [name.box, found.handle]
            author.badge = name.badge
        }
        return author
    }

    /// "@_example" can be read as "example": on the post's own page, the gray
    /// word under the name, a bit further to the right.
    private func withAt(_ line: Line) -> Line {
        guard line.text.wholeMatch(of: #/[A-Za-z0-9_ ]{1,15}/#) != nil, map.isGray(line.box), let name = lines.last(where: {
            $0.box.maxY <= line.box.midY && line.box.minY - $0.box.maxY < line.box.height * 1.2 && (0.02...0.08).contains((line.box.minX - $0.box.minX) / width)
        }), !map.isGray(name.box) else { return line }
        let box = CGRect(x: name.box.minX, y: line.box.minY, width: line.box.maxX - name.box.minX, height: line.box.height)
        return Line(text: "@" + line.text, box: box, handle: box)
    }

    /// In the timeline, the badge can split the row in two: the name, and
    /// "@example · 2 h".
    private func besideName(_ line: Line) -> Line {
        guard line.text.hasPrefix("@"), let name = lines.last(where: {
            abs($0.box.midY - line.box.midY) < line.box.height / 2 && $0.box.maxX < line.box.minX && $0.box.minX > width * 0.1 && !map.isGray($0.box)
        }) else { return line }
        return Line(text: name.text + " " + line.text, box: name.box.union(line.box), handle: line.handle)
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

    func beforeLastWord(_ line: Line) -> CGRect {
        guard let last = line.lastWord else { return line.box }
        return CGRect(x: line.box.minX, y: line.box.minY, width: max(0, last.minX - line.box.minX - 8), height: line.box.height)
    }

    func cleanName(_ raw: String) -> String {
        // X signs its screenshots with "X.com" at the other end of this row.
        raw.replacing(#/\s+[XХ]\.com$/#, with: "").trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "•·●©®✓✔°*\\|")))
    }

    /// `seen` is false when the picture has no visible edge and its place is a guess.
    func avatar(leftOf handle: CGRect, from top: CGRect) -> (box: CGRect, seen: Bool)? {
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
        guard let x0 = inked.first, var x1 = inked.last else { return nil }
        // Vision may place the handle over the picture: go on to its edge.
        while x1 >= right - 1, x1 + 1 < map.width, x1 - x0 < map.width / 5, sample.contains(where: { map.isInk(x1 + 1, $0) }) { x1 += 1 }
        let side = min(x1 - x0, y1 - y0) + 1
        guard side < map.width / 5 else { return nil }
        // A white picture on a white page has no visible edge: use the place
        // X gives it, from the margin to just before the name.
        let margin = Int(width * 0.04), room = min(Int(width * 0.1), right - margin)
        if side < room * 4 / 5 {
            let middle = handle == top ? Int(top.minY) + room * 2 / 5 : Int((top.minY + handle.maxY) / 2)
            return (CGRect(x: margin, y: max(0, middle - room / 2), width: room, height: room), false)
        }
        return (CGRect(x: x0, y: y0, width: side, height: side), true)
    }
}
