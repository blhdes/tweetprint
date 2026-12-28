import CoreGraphics
import Foundation

/// Where the post ends: what X writes around it is gray, in every language,
/// and what comes after it belongs to someone else.
nonisolated extension PostParser {
    func bodyRows(of author: Author, photo: CGRect?) -> [Line] {
        let read = lines.filter { line in
            line.box.midY > author.bottom + line.box.height * 0.3 && !(photo?.insetBy(dx: 0, dy: -4).contains(CGPoint(x: line.box.midX, y: line.box.midY)) ?? false)
        }
        let left = margin(of: author), usual = read.map(\.box.height).sorted().dropFirst(read.count / 2).first ?? 0
        let all = rows(read)
        let below = all.map { isButton($0) ? $0 : withEmojis($0, among: all, from: left, usual: usual) }.filter { !$0.text.isEmpty }
        var body: [Line] = [], end: CGFloat?
        for row in below {
            // 🔢 has two rows of numbers, so its line can be read twice.
            if let last = body.last, row.plain != nil, last.plain != nil, min(last.box.maxY, row.box.maxY) - row.box.minY > max(last.box.height, row.box.height) * 0.7,
               last.text.commonPrefix(with: row.text).count > min(last.text.count, row.text.count) / 2 {
                if row.text.count > last.text.count { body[body.count - 1] = row }
                continue
            }
            end = row.box.minY
            if let previous = body.last {
                // Below a photo, or far below the last line: something else,
                // unless the author left those lines empty.
                let gap = row.box.minY - previous.box.maxY
                let crossesPhoto = photo.map { $0.minY > previous.box.midY && $0.maxY < row.box.midY } ?? false
                if crossesPhoto || (gap > previous.box.height * 3.5 && !continues(row, body[0])) { break }
            } else if isBeforeText(row, of: author) {
                continue
            }
            if isFooter(row, after: body.last, of: author) { break }
            body.append(row)
            end = nil
        }
        return withEmojiRows(body, from: author.bottom, to: min(end ?? .infinity, photo?.minY ?? .infinity), left: left)
    }

    /// Where its text starts: under the author's picture in the post's own page, and
    /// under the name in the timeline, where the name and the "@" share a row.
    private func margin(of author: Author) -> CGFloat {
        let isPage = author.boxes.count > 1 && abs(author.boxes[0].midY - author.boxes[1].midY) > author.boxes[1].height / 2
        return max(0, (isPage ? author.avatar?.minX : author.boxes.map(\.minX).min() ?? 0) ?? 0) - 6
    }

    /// With the rows that only have emojis: above, between two others or below.
    private func withEmojiRows(_ body: [Line], from top: CGFloat, to end: CGFloat, left: CGFloat) -> [Line] {
        // The words of a post are all the same size. With none, X's own.
        let size = body.map(\.box.height).sorted().dropFirst(body.count / 2).first ?? width * 0.042
        var out: [Line] = [], top = top
        for row in body {
            out += emojiRows(from: top, to: row.box.minY, left: left, size: size) + [row]
            top = row.box.maxY
        }
        return out + emojiRows(from: top, to: min(end, top + size * 5, CGFloat(map.height)), left: left, size: size)
    }

    /// The first photo below can be from a reply, or from the next post.
    func belongs(_ photo: CGRect, to author: Author) -> Bool {
        let between = rows(lines.filter { $0.box.midY > author.bottom + $0.box.height * 0.3 && $0.box.midY < photo.minY })
        for (i, row) in between.enumerated() {
            // "Show translation" also goes between the text and its photo.
            if isButton(row) || i == 0 && isBeforeText(row, of: author) { continue }
            if isFooter(row, after: i > 0 ? between[i - 1] : nil, of: author) { return false }
        }
        return true
    }

    /// "Replying to @example" or "Show translation", between the author and the
    /// text.
    private func isBeforeText(_ row: Line, of author: Author) -> Bool {
        (isGray(row) || isButton(row)) && !Self.isDate(row.text) && row.box.minY - author.bottom < row.box.height * 2
    }

    /// The same black or white, the same margin and about the same size as the
    /// words before it.
    private func continues(_ row: Line, _ first: Line) -> Bool {
        (isStrong(row) || row.isOnlyEmojis) && abs(row.box.minX - first.box.minX) < CGFloat(map.width) * 0.02 && (0.7...1.4).contains(row.box.height / first.box.height)
    }

    /// Black on white or white on black, as X writes the words of a post.
    private func isStrong(_ row: Line) -> Bool { (map.strength(row.plain ?? row.box) ?? 0) > 0.5 }

    /// "18:42 · 23 dic 2026", in any language: a time, and a year or a dot.
    static func isDate(_ text: String) -> Bool {
        text.count < 80 && text.contains(#/(?:^|\D)\d{1,2}[:.]\d{2}(?:\D|$)/#) && text.contains(#/\b20\d\d\b|20\d\d年|[·•・]/#)
    }

    func isGray(_ row: Line) -> Bool {
        // A white icon before the words is read as a dot: leave it out.
        let icon = row.text.first.map { $0.isLetter || $0.isNumber || "@#¿¡\"«“(".contains($0) } ?? true ? 0 : row.box.height * 1.1
        let box = row.plain ?? row.box
        return map.isGray(CGRect(x: box.minX + icon, y: box.minY, width: max(0, box.width - icon), height: box.height))
    }

    private func isFooter(_ row: Line, after previous: Line?, of author: Author) -> Bool {
        let text = row.text
        // Many are gray, like X's own words.
        if row.isOnlyEmojis { return false }
        if isGray(row) || isButton(row) { return true }
        // X's date and counters are gray. In black, "3 - 1", "10:00 · Taller"
        // or "1998, 2004" were written by the author.
        if isStrong(row) { return isReply(row, to: author) }
        if Self.isDate(text) { return true }
        // Only counters: "312  1,2 mil  9.871".
        let leftovers = text.replacing(#/[\d.,]+\s?(mil|mill|mi|Mio|Mln|Tsd|K|k|M|B|万|亿|萬|億)?\b/#, with: "")
        let numbers = text.matches(of: #/\d[\d.,]*/#).count
        if numbers > 0, leftovers.count(where: \.isLetter) <= 1, numbers > 1 || (previous.map { row.box.minY - $0.box.maxY > $0.box.height } ?? false) { return true }
        return isReply(row, to: author)
    }

    /// The buttons X puts around the text, in gray or in the color each person
    /// chose. The icon before them can be read as a letter: "O Mostrar traducción".
    private func isButton(_ row: Line) -> Bool {
        let text = row.text.lowercased(), icon = text.firstWord
        let starts = [text[...], icon.count <= 2 ? text.dropFirst(icon.count) : ""].map { $0.drop { !$0.isLetter } }
        return (map.isColorful(row.plain ?? row.box) || !isStrong(row)) && Self.buttons.contains { button in starts.contains { $0.hasPrefix(button) } }
    }

    /// Someone else's. In the timeline the text sits beside the author's own
    /// picture, or beside the line that joins a thread.
    private func isReply(_ row: Line, to author: Author) -> Bool {
        // The "@" of who writes is gray: in a quoted post, in an ad, in the
        // next post. A mention has color.
        if let handle = row.handle, map.isGray(handle) { return true }
        let text = row.text
        guard let match = text.firstMatch(of: Self.handle), let other = avatar(leftOf: row.box, from: row.box) else { return false }
        if let own = author.avatar, own.intersects(other.box) { return false }
        return other.seen || text[match.range.upperBound...].contains(#/^\s*[·•・]/#)
    }

    /// "Show more", "Translate post" and "Show original" in the app's languages.
    private static let buttons = [
        "show more", "translate post", "show translation", "show original", "translated from",
        "mostrar más", "traducir post", "traducir tweet", "ver traducción", "mostrar traducción", "ver original", "mostrar original", "traducido",
        "mehr anzeigen", "post übersetzen", "übersetzung anzeigen", "original anzeigen", "übersetzt",
        "voir plus", "afficher plus", "traduire le post", "voir la traduction", "voir l", "afficher l", "traduit",
        "mostra altro", "traduci post", "mostra traduzione", "mostra originale", "tradotto",
        "mostrar mais", "traduzir post", "mostrar tradução", "traduzido",
        "さらに表示", "ポストを翻訳", "翻訳を表示", "原文を表示",
        "显示更多", "翻译帖子", "显示翻译", "显示原文", "查看原文",
    ]
}
