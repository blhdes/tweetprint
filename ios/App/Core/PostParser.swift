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

    /// With the other alphabets' letters that look like ours, and an "l" read
    /// as a line: see `latin`.
    static var handle: Regex<(Substring, Substring)> { #/@\s?((?:[A-Za-z0-9_ØøАВЕКМНОРСТУХаеорсух]|\|(?=[A-Za-z0-9_])){1,15})/# }
    var width: CGFloat { CGFloat(map.width) }

    func parse() throws -> Reading {
        var reading = Reading()
        reading.background = PixelMap.color(map.background)

        guard let author = try findAuthor() else {
            // Not a post: keep all the text.
            reading.text = LinkCleaner.clean(join(rows(lines)))
            reading.kept = lines.map(\.box)
            return reading
        }
        reading.name = author.name
        reading.handle = author.handle
        reading.kept = author.boxes
        if let badge = author.badge {
            reading.badge = badge.badge
            reading.kept.append(badge.box)
        }
        if let box = author.avatar {
            reading.avatar = image.cropping(to: box)
            reading.avatarBox = box
            reading.kept.append(box)
        }

        let photo = findPhoto(below: author.bottom).flatMap { belongs($0, to: author) ? $0 : nil }
        let body = bodyRows(of: author, photo: photo)
        reading.text = LinkCleaner.clean(Self.inOneAlphabet(withQuote(join(body))))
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
    /// Only a post says when: next to the handle, or under the text. With a
    /// tall photo the date is off the screen, but the page still has its title.
    private func isPost(_ author: Author, _ reading: Reading) -> Bool {
        guard author.avatar != nil, !reading.name.isEmpty, !reading.text.isEmpty || reading.photo != nil,
              author.after.count(where: \.isLetter) <= 14 else { return false }
        return author.after.contains(where: \.isNumber) || lines.contains { $0.box.minY > author.bottom && Self.isDate($0.text) || isTitle($0) }
    }

    /// At the top and in the middle: the post's own page.
    static let titles: Set = ["Post", "Tweet", "ポスト", "帖子", "貼文"]

    func isTitle(_ line: Line) -> Bool {
        Self.titles.contains(line.text)
            && line.box.maxY < CGFloat(map.height) * 0.12 && abs(line.box.midX - width / 2) < width * 0.03
    }

    // MARK: Text

    /// Joins pieces that sit on the same row (an emoji can split a line in two).
    func rows(_ lines: [Line]) -> [Line] {
        var out: [Line] = []
        for line in lines.sorted(by: { $0.box.midY < $1.box.midY }) {
            if let last = out.last, abs(last.box.midY - line.box.midY) < min(last.box.height, line.box.height) * 0.5 {
                let pair = [last, line].sorted { $0.box.minX < $1.box.minX }
                let words = pair[0].words + pair[1].words.map { $0.moved(by: pair[0].text.count + 1) }
                out[out.count - 1] = Line(text: pair[0].text + " " + pair[1].text, box: last.box.union(line.box), handle: pair[0].handle ?? pair[1].handle, words: words)
            } else {
                out.append(line)
            }
        }
        return out
    }

    /// The mark that opens a quote can be read as "¿", "¡" or "i". Then the one
    /// that closes it is left alone.
    private func withQuote(_ text: String) -> String {
        guard text.count(where: { "\"“”".contains($0) }) % 2 == 1, !text.contains(#/[?!]/#) else { return text }
        return text.replacing(#/^(?:[¿¡]|i(?!Phone|Pad|Pod|Mac|OS|Cloud|Tunes|Message|Movie))(?=\p{Lu})/#, with: "\"")
    }

    /// A long link wraps onto the next row and ends in "…", sometimes read as
    /// a single dot. Then its color gives it away.
    private func isRestOfLink(_ row: Line) -> Bool {
        let word = row.text.firstWord
        if word.hasSuffix("…") || word.hasSuffix("...") { return true }
        return word == row.text && !"#＃@".contains(word.first ?? "#") && map.isColorful(row.box)
    }

    /// Rebuilds the paragraphs: a wrapped line continues the sentence, a big
    /// gap is a blank line, and a line cut short on purpose stays cut.
    /// `edge` is where the text wraps, if it's known.
    func join(_ rows: [Line], upTo edge: CGFloat? = nil) -> String {
        guard var out = rows.first?.text, let longest = rows.map(\.box.maxX).max() else { return "" }
        // In a whole iPhone screenshot the text always wraps at the same place.
        // In a cut one, the longest line shows where.
        let edge = edge ?? (map.height * 2 > map.width * 3 ? width * 0.95 : min(longest, width * 0.93))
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
            // A list, with numbers, dots or emojis.
            let isList = row.text.first?.isEmoji ?? false && previous.text.first?.isEmoji ?? false
            if isList || row.text.firstMatch(of: #/^(\d{1,2}[.)]|[-–•·])\s/#) != nil {
                out += "\n" + row.text
                continue
            }
            // Would the next word have fitted? Then the author broke the line.
            let letter = previous.box.width / max(previous.text.letters, 1)
            let isUnspaced = row.text.first?.isUnspaced ?? false
            let word = (isUnspaced ? 2 : row.text.firstWord.letters + 1) * letter
            let cut = previous.box.maxX + word < edge - letter * 2
            let joint = isUnspaced && previous.text.last?.isUnspaced ?? false ? "" : " "
            out += (cut ? "\n" : joint) + row.text
        }
        // Vision drops the space between a mention and a word in Japanese.
        return out.replacing(#/(@[A-Za-z0-9_]{1,15})(?=[\u{3040}-\u{30FF}\u{4E00}-\u{9FFF}])/#) { "\($0.1) " }
    }
}

nonisolated extension String {
    var firstWord: String { String(prefix { !$0.isWhitespace }) }
    var lastWord: String { String(reversed().prefix { !$0.isWhitespace }.reversed()) }
    /// How long it is. An emoji takes up as much as two letters and a bit.
    var letters: CGFloat { reduce(0) { $0 + ($1.isEmoji ? 2.4 : 1) } }
}

nonisolated extension Character {
    /// Japanese and Chinese have no spaces between words.
    var isUnspaced: Bool { unicodeScalars.first.map { (0x3000...0x9FFF).contains($0.value) || (0xFF00...0xFFEF).contains($0.value) } ?? false }
}
