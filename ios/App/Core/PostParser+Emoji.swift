import CoreGraphics

/// Vision doesn't know emojis: it leaves them out, or reads a letter or a sign
/// in their place. So they're looked for in the picture: see `EmojiAtlas`.
nonisolated extension PostParser {
    struct Emoji {
        let text: String
        /// What's drawn, and the letter it's drawn in, which is wider.
        let box: CGRect
        let letter: ClosedRange<CGFloat>
        /// Of its letter. In X, with a space between there's 0.23 or more, and without it
        /// 0.13 or less.
        static let space = 0.18
    }

    /// The emojis on this row. `size` is about as tall as its words.
    func emojis(on row: CGRect, size: CGFloat) -> [Emoji] {
        let things = map.drawings(in: CGRect(x: row.minX, y: row.midY - size * 1.3, width: row.width, height: size * 2.6))
            .filter { abs($0.midY - row.midY) < size * 0.75 && $0.width * $0.height > size / 6 }
        var found: [(match: EmojiAtlas.Match, box: CGRect)] = []
        for first in things.indices {
            // Some are drawn in pieces: 👀, ✨, ‼️.
            var box = things[first]
            for next in first..<min(things.count, first + 8) {
                box = box.union(things[next])
                if box.width > size * 1.8 { break }
                // Letters are smaller, and have no color.
                let (least, most) = (min(box.width, box.height), max(box.width, box.height)), color = map.color(box)
                guard most > size * 0.75, color > 0.08 || least > size * 0.6 else { continue }
                guard let match = EmojiAtlas.over(map.background).match(box, in: map), isRight(match, color: color), (0.7...2).contains(match.letter / size) else { continue }
                found.append((match, box))
            }
        }
        // The most alike first: a piece of an emoji can look a bit like another one.
        return found.sorted { $0.match.distance < $1.match.distance }.reduce(into: []) { out, found in
            if out.contains(where: { $0.box.intersects(found.box) }) { return }
            let start = found.box.minX - found.match.margin
            out.append(Emoji(text: found.match.emoji, box: found.box, letter: start...start + found.match.letter))
        }.sorted { $0.box.minX < $1.box.minX }
    }

    /// The right ones are at 0.03 or less, and what isn't an emoji, at 0.17 or more. In
    /// between there's some icon, black or gray. A light skin on white, or a flag with
    /// stripes, change a lot with half a pixel.
    private func isRight(_ match: EmojiAtlas.Match, color: Double) -> Bool {
        let isFlag = match.emoji.unicodeScalars.first.map { (0x1F1E6...0x1F1FF).contains($0.value) } ?? false
        return match.distance < (isFlag ? 0.1 : color > 0.25 ? 0.065 : 0.042)
    }

    /// The line with its emojis, each one in its place, and without what was read
    /// instead of them. `usual` is how tall the lines of the post are.
    func withEmojis(_ line: Line, among rows: [Line], from left: CGFloat, usual: CGFloat) -> Line {
        if holdsTwoRows(line, usual: usual) { return line.without(strays(in: line)) }
        var line = line
        // What's written inside an emoji, like the number of 📟, is much smaller.
        if line.box.height < usual * 0.6 { line.box = line.box.insetBy(dx: 0, dy: (line.box.height - usual) / 2) }
        let size = min(max(line.box.height, usual * 0.85), usual * 1.3)
        // Vision's box leaves out the ones at the start and at the end.
        let start = max(left, line.box.minX - size * 6), end = min(width, line.box.maxX + size * 8)
        let found = emojis(on: CGRect(x: start, y: line.box.minY, width: max(0, end - start), height: size), size: size)
            // Vision can make a line taller than it is, and reach the emojis of the next one.
            .filter { emoji in !rows.contains { abs($0.box.midY - emoji.box.midY) < abs(line.box.midY - emoji.box.midY) / 2 } }
        let mine = beside(line.box, found, upTo: size * 1.5)
        return mine.isEmpty ? line.without(strays(in: line)) : written(readAgain(line, without: mine, from: left) ?? line, with: mine)
    }

    /// Vision can take two rows for one: then there's no telling where an emoji goes.
    private func holdsTwoRows(_ line: Line, usual: CGFloat) -> Bool {
        guard line.box.height > usual * 1.5 else { return false }
        let rows = map.drawings(in: line.box).sorted { $0.minY < $1.minY }.reduce(into: [CGRect]()) { rows, thing in
            if let last = rows.last, thing.minY <= last.maxY { rows[rows.count - 1] = last.union(thing) } else { rows.append(thing) }
        }
        return rows.count { $0.height > usual * 0.4 } > 1
    }

    /// The same words with the emojis painted over: one beside a word can add a letter to
    /// it that isn't there. Nil if it changes anything else: the first reading had the
    /// whole post to know its language.
    private func readAgain(_ line: Line, without emojis: [Emoji], from left: CGFloat) -> Line? {
        // A short word between an emoji and the edge can have been left out.
        let row = emojis.reduce(line.box) { $0.union(CGRect(x: $1.box.minX, y: line.box.midY, width: $1.box.width, height: 0)) }
        let area = CGRect(x: max(left, row.minX - row.height * 4), y: row.minY, width: 0, height: row.height).union(CGRect(x: row.maxX + row.height * 4, y: row.midY, width: 0, height: 0))
            .insetBy(dx: 0, dy: -row.height * 0.25).intersection(CGRect(x: 0, y: 0, width: width, height: CGFloat(map.height))).integral
        guard let picture = image.cropping(to: area), let context = CGContext(
            data: nil, width: picture.width, height: picture.height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { return nil }
        context.draw(picture, in: CGRect(origin: .zero, size: area.size))
        context.setFillColor(PixelMap.color(map.background))
        // From the bottom, as Core Graphics counts.
        for emoji in emojis { context.fill(CGRect(x: emoji.box.minX - area.minX, y: area.maxY - emoji.box.maxY, width: emoji.box.width, height: emoji.box.height).insetBy(dx: -2, dy: -2)) }
        guard let clean = context.makeImage(), let found = try? read(clean) else { return nil }
        let again = rows(found).map { line in
            Line(text: line.text, box: line.box.offsetBy(dx: area.minX, dy: area.minY), lastWord: line.lastWord?.offsetBy(dx: area.minX, dy: area.minY), handle: line.handle?.offsetBy(dx: area.minX, dy: area.minY),
                 words: line.words.map { Line.Piece(place: $0.place, box: $0.box.offsetBy(dx: area.minX, dy: area.minY), isMark: $0.isMark, isLoose: $0.isLoose) })
        }
        // Only its own row: the ones around come in a bit.
        guard let same = again.min(by: { abs($0.box.midY - line.box.midY) < abs($1.box.midY - line.box.midY) }), abs(same.box.midY - line.box.midY) < line.box.height / 2 else { return nil }
        func letters(_ text: String) -> [Character] { Array(text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).filter { !$0.isWhitespace }) }
        // Out of the words that were read there can only be fewer letters. Beside them, more words.
        let read = line.words.filter { word in !emojis.contains { $0.box.contains(CGPoint(x: word.box.midX, y: word.box.midY)) } || line.words.count > 1 }
        let known = same.words.filter { $0.box.midX > line.box.minX && $0.box.midX < line.box.maxX }.map { String(same.text.dropFirst($0.place.lowerBound).prefix($0.place.count)) }.joined()
        let before = letters(line.words.isEmpty || read.isEmpty ? "" : line.text), after = letters(known), all = letters(same.text)
        guard (0...4).contains(before.count - after.count), all.count != before.count, !all.isEmpty else { return nil }
        var pending = after[...]
        for letter in before where letter == pending.first { pending.removeFirst() }
        return pending.isEmpty ? same : nil
    }

    /// The ones in the line or right after it, one beside the other. Further away it's
    /// something else, like the button of a post.
    private func beside(_ box: CGRect, _ emojis: [Emoji], upTo gap: CGFloat) -> [Emoji] {
        var (box, near) = (box, [Emoji]()), left = emojis
        while let i = left.firstIndex(where: { $0.box.minX - box.maxX < gap && box.minX - $0.box.maxX < gap }) {
            box = box.union(left[i].box)
            near.append(left.remove(at: i))
        }
        return near.sorted { $0.box.minX < $1.box.minX }
    }

    private func written(_ line: Line, with emojis: [Emoji]) -> Line {
        var line = line
        let size = line.box.height
        let band = CGRect(x: line.box.minX - size, y: line.box.midY - size * 0.95, width: line.box.width + size * 2, height: size * 1.9)
        let letters = map.drawings(in: band).filter { thing in
            abs(thing.midY - line.box.midY) < size * 0.6 && !emojis.contains { $0.box.insetBy(dx: -1, dy: -1).contains(CGPoint(x: thing.midX, y: thing.midY)) }
        }
        func drawn(_ word: Line.Piece) -> [CGRect] { letters.filter { (word.box.minX - 1...word.box.maxX + 1).contains($0.midX) } }
        // With nothing else drawn there, what was read is the emoji.
        let gone = line.words.filter { word in !word.isMark && emojis.contains { $0.box.intersects(word.box) } && drawn(word).isEmpty }.map(\.place)
        // Signs at the end of a word can also be the emoji: "@ejemplo!!" for "@ejemplo‼️".
        let signs = line.words.filter { !gone.contains($0.place) }.compactMap { word -> Range<Int>? in
            guard let last = drawn(word).last, emojis.contains(where: { $0.box.minX > last.midX && $0.box.midX < word.box.maxX }) else { return nil }
            let end = line.text.dropFirst(word.place.lowerBound).prefix(word.place.count).reversed().prefix { !$0.isLetter && !$0.isNumber }.count
            return end > 0 && end < word.place.count ? word.place.upperBound - end..<word.place.upperBound : nil
        }
        let words = line.words.filter { !gone.contains($0.place) }
        line.plain = words.isEmpty ? nil : line.box
        let edges = letters.map { ($0.minX, $0.maxX) } + emojis.map { ($0.letter.lowerBound, $0.letter.upperBound) }

        let placed = emojis.map { emoji in
            let (start, end) = (emoji.letter.lowerBound, emoji.letter.upperBound), space = (end - start) * Emoji.space
            let before = edges.filter { ($0.0 + $0.1) / 2 < emoji.box.midX && $0.0 != start }.map(\.1).max()
            let after = edges.filter { ($0.0 + $0.1) / 2 > emoji.box.midX && $0.0 != start }.map(\.0).min()
            return Line.Placed(
                text: emoji.text, place: place(of: emoji, among: words, drawn: drawn),
                hasSpace: (before.map { start - $0 > space } ?? false, after.map { $0 - end > space } ?? false))
        }
        line = line.without(gone + signs + strays(in: line), adding: placed)
        line.box = emojis.reduce(line.box) { $0.union($1.box) }
        if let last = words.last, let emoji = emojis.last, emoji.box.midX > last.box.midX { line.lastWord = nil }
        return line
    }

    /// After how many letters of the line it goes.
    private func place(of emoji: Emoji, among words: [Line.Piece], drawn: (Line.Piece) -> [CGRect]) -> Int {
        var place = 0
        for word in words {
            let letters = drawn(word), before = letters.count { $0.midX < emoji.box.midX }
            if letters.isEmpty { if word.box.midX < emoji.box.midX { place = word.place.upperBound }; continue }
            if before == letters.count { place = word.place.upperBound; continue }
            // In the middle of a word.
            if before > 0 { place = word.place.lowerBound + Int((Double(word.place.count * before) / Double(letters.count)).rounded()) }
            break
        }
        return place
    }

    /// Rows with only emojis, which Vision doesn't see.
    func emojiRows(from top: CGFloat, to bottom: CGFloat, left: CGFloat, size: CGFloat) -> [Line] {
        guard bottom - top > size * 0.9 else { return [] }
        var rows: [[CGRect]] = []
        for thing in map.drawings(in: CGRect(x: left, y: top, width: width - left, height: bottom - top)).sorted(by: { $0.midY < $1.midY }) {
            if let last = rows.last?.whole, thing.midY < last.maxY { rows[rows.count - 1].append(thing) } else { rows.append([thing]) }
        }
        return rows.compactMap { things in
            guard let row = things.whole, row.height < size * 2, row.minX - left < size * 2 else { return nil }
            let emojis = emojis(on: row.insetBy(dx: -2, dy: 0), size: size)
            guard !emojis.isEmpty else { return nil }
            guard things.allSatisfy({ thing in emojis.contains { $0.box.insetBy(dx: -1, dy: -1).intersects(thing) } }) else {
                // With a word that wasn't read because of them.
                return readAgain(Line(text: "", box: row), without: emojis, from: left).map { written($0, with: emojis) }
            }
            let text = zip(emojis, [nil] + emojis.map(Optional.some)).map { emoji, last in
                (last.map { emoji.letter.lowerBound - $0.letter.upperBound > (emoji.letter.upperBound - emoji.letter.lowerBound) * Emoji.space } ?? false ? " " : "") + emoji.text
            }.joined()
            return Line(text: text, box: emojis.map(\.box).whole ?? row)
        }
    }

    /// Emojis that aren't known, read as letters: the color gives them away, or the
    /// size. Hashtags, mentions and links have color too: the first two start with a
    /// mark, and a link is longer.
    private func strays(in line: Line) -> [Range<Int>] {
        var runs: [[Line.Piece]] = []
        for piece in line.words where piece.isLoose && isStray(piece, in: line) {
            if let last = runs.last?.last, last.place.upperBound == piece.place.lowerBound, !piece.isMark { runs[runs.count - 1].append(piece) } else { runs.append([piece]) }
        }
        return runs.filter { $0.count <= 3 && !$0[0].isMark }.flatMap { $0.map(\.place) }
    }

    /// A bit of color is enough: some emojis are almost white, and a letter has
    /// none. When Vision leaves an emoji out, its place goes to the letter
    /// beside it, and that one stays. So do the numbers people list things with.
    private func isStray(_ piece: Line.Piece, in line: Line) -> Bool {
        let letters = line.text.dropFirst(piece.place.lowerBound).prefix(piece.place.count)
        if letters.allSatisfy(\.isNumber) { return false }
        // Vision's box can hold the edge of the rows around it.
        let middle = piece.box.insetBy(dx: 0, dy: piece.box.height / 4)
        return map.color(middle) > 0.1 && !map.holdsLetter(middle) || isHuge(letters, piece.box, in: line)
    }

    /// Some emojis are black and white, but no letter is as wide and as tall.
    private func isHuge(_ letters: Substring, _ box: CGRect, in line: Line) -> Bool {
        // In a short line there is no telling how wide a letter is.
        guard line.text.count >= 12, letters.allSatisfy({ $0.isASCII && !"%&WMmw".contains($0) || "•·●".contains($0) }) else { return false }
        let letter = line.box.width / CGFloat(line.text.count)
        // Vision's box can cut them, or hold the edge of the next letter.
        let drawn = map.blocks(in: box.insetBy(dx: 0, dy: -letter / 3)).filter { $0.width > letter / 5 }
        return drawn.count >= letters.count && drawn.allSatisfy { min($0.width, $0.height) > letter * 1.8 }
    }
}

nonisolated extension ScreenshotReader.Line {
    /// A word, and where it is. In Japanese and Chinese, which have no spaces, a letter.
    struct Piece {
        let place: Range<Int>
        var box: CGRect
        /// It starts a hashtag, a mention or a price.
        let isMark: Bool
        /// One or two letters, or only signs: it could be an emoji.
        let isLoose: Bool

        func moved(by letters: Int) -> Piece { Piece(place: place.lowerBound + letters..<place.upperBound + letters, box: box, isMark: isMark, isLoose: isLoose) }
    }

    /// An emoji, after how many letters it goes, and if there's a space on each side.
    struct Placed {
        let text: String
        let place: Int
        let hasSpace: (before: Bool, after: Bool)
    }

    var isOnlyEmojis: Bool { text.contains(where: \.isEmoji) && text.allSatisfy { $0.isEmoji || $0 == " " } }

    static func pieces(of text: String, at box: (Range<String.Index>) -> CGRect?) -> [Piece] {
        text.split(whereSeparator: \.isWhitespace).flatMap { word -> [(Range<String.Index>, Bool)] in
            if word.contains(where: \.isUnspaced) { return word.indices.map { ($0..<text.index(after: $0), true) } }
            return [(word.startIndex..<word.endIndex, word.count <= 2 || !word.contains { $0.isLetter || $0.isNumber })]
        }.compactMap { range, isLoose in
            let start = text.distance(from: text.startIndex, to: range.lowerBound), piece = text[range]
            return box(range).map { Piece(place: start..<start + piece.count, box: $0, isMark: "#＃@＠$".contains(piece.first ?? " "), isLoose: isLoose) }
        }
    }

    /// The same words, after changing one stretch of the text for a longer or a
    /// shorter one.
    func pieces(changing place: Range<Int>, by letters: Int) -> [Piece] {
        words.compactMap { word in
            if word.place.upperBound <= place.lowerBound { return word }
            let isAfter = word.place.lowerBound >= place.upperBound
            // The one that changes: as long as it's now.
            let start = word.place.lowerBound + (isAfter ? letters : 0), end = word.place.upperBound + letters
            return start < end ? Piece(place: start..<end, box: word.box, isMark: word.isMark, isLoose: word.isLoose && isAfter) : nil
        }
    }

    /// Without these stretches of its text, and with these emojis in their place.
    func without(_ gone: [Range<Int>], adding emojis: [Placed] = []) -> Self {
        let letters = Array(text)
        var line = self, out = "", isGlued = false
        for i in 0...letters.count {
            for emoji in emojis where emoji.place == i {
                while out.last == " " { out.removeLast() }
                if emoji.hasSpace.before, !out.isEmpty { out += " " }
                out += emoji.text
                if emoji.hasSpace.after { out += " " }
                isGlued = !emoji.hasSpace.after
            }
            guard i < letters.count, !gone.contains(where: { $0.contains(i) }) else { continue }
            if isGlued, letters[i] == " " { continue }
            isGlued = false
            out.append(letters[i])
        }
        if gone.contains(where: { $0.upperBound >= letters.count }) { line.lastWord = nil }
        line.text = out.split(separator: " ").joined(separator: " ")
        line.words = []
        return line
    }
}

nonisolated extension Character {
    /// Digits and signs like "#" also count as emojis for Unicode: not here.
    var isEmoji: Bool {
        guard let first = unicodeScalars.first?.properties else { return false }
        return first.isEmojiPresentation || first.isEmoji && unicodeScalars.count > 1
    }
}
