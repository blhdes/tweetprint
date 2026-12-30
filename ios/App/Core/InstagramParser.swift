import CoreGraphics
import Foundation

/// Puts together a post of Instagram: the photo and who posted it, and its words only if
/// all of them are there. Instagram cuts them after a line, so most of the time they come
/// in another screenshot.
nonisolated struct InstagramParser {
    typealias Line = ScreenshotReader.Line

    let image: CGImage
    let page: InstagramPage
    /// Reads some rows of the screenshot, in the language of the lines that are given back.
    let lines: (Range<Int>, ([Line]) -> [Line]) throws -> [Line]
    /// Reads a small drawing.
    let read: (CGImage) throws -> [Line]

    private var pt: CGFloat { page.pt }
    private var width: CGFloat { CGFloat(page.map.width) }

    private struct Caption {
        /// As it's read each time.
        var users: [String]
        var text: String
        var rows: [Line]
        var isWhole: Bool
    }

    /// Nil if there's neither a whole photo with its author nor a caption.
    func parse() throws -> Reading? {
        var reading = Reading()
        reading.isInstagram = true
        reading.background = PixelMap.color(page.map.background)
        let whole = page.posts.first { $0.photo != nil }
        guard let post = whole ?? page.posts.first(where: { $0.words.height > 20 * pt }) else { return nil }

        let author = try post.header.flatMap { try author(in: $0) }
        let caption = try caption(of: post, by: author?.users.first)
        guard whole != nil || caption != nil else { return nil }
        reading.handle = Self.agreed((author?.users ?? []) + (caption?.users ?? []))
        // Some adverts sign with a name instead of a user.
        if reading.handle.isEmpty, let author { reading.name = author.line }
        if let author, let header = post.header {
            reading.kept.append(author.box)
            // The picture is 32 points wide, inside the ring of its stories.
            let face = CGRect(x: 10.7 * pt, y: header.midY - 16 * pt, width: 32 * pt, height: 32 * pt).integral
            reading.avatar = image.cropping(to: face)
            reading.avatarBox = face
            reading.kept.append(face)
        }
        if let photo = post.photo {
            reading.photo = image.cropping(to: photo)
            reading.photoBox = photo
            reading.kept.append(photo)
        }
        if let caption {
            if caption.isWhole {
                reading.text = caption.text
                reading.kept += caption.rows.map(\.box)
            } else {
                reading.opening = caption.text
            }
        }
        reading.isPost = !reading.handle.isEmpty && (reading.photo != nil || !reading.text.isEmpty)
        return reading
    }

    // MARK: Author

    private func author(in header: CGRect) throws -> (users: [String], line: String, box: CGRect)? {
        // Read as it is: corrected, «ejmpl» comes out as a word.
        let place = CGRect(x: 48 * pt, y: header.minY, width: width - 92 * pt, height: header.height).integral
        guard let picture = image.cropping(to: place) else { return nil }
        func top(_ picture: CGImage) throws -> (user: String?, line: String, box: CGRect)? {
            // Beside the picture. The place or the song goes under it, and the buttons further away.
            guard let line = try read(picture).filter({ $0.box.minX < 16 * pt }).min(by: { $0.box.minY < $1.box.minY }) else { return nil }
            let box = line.box.offsetBy(dx: place.minX, dy: place.minY)
            return (Self.user(at: line.text).map { withLows($0, in: line, at: box) }, line.text, box)
        }
        let plain = try top(picture), clear = try top(withoutFaint(picture))
        guard let best = plain ?? clear else { return nil }
        // Longer with something faint over it: the end isn't of the user.
        if let clear, let long = plain?.user, let short = clear.user, long.count > short.count, long.hasPrefix(short) { return ([short], clear.line, clear.box) }
        return ([plain?.user, clear?.user].compactMap { $0 }, best.line, best.box)
    }

    /// Without what's almost the color of the page: the place and the song take turns under
    /// the user, and one that's fading can be over it.
    private func withoutFaint(_ picture: CGImage) -> CGImage {
        let (w, h, page) = (picture.width, picture.height, page.map.background), ground = [page.r, page.g, page.b]
        guard let context = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue),
              let bytes = context.data?.bindMemory(to: UInt8.self, capacity: w * h * 4) else { return picture }
        context.draw(picture, in: CGRect(x: 0, y: 0, width: w, height: h))
        for i in stride(from: 0, to: w * h * 4, by: 4) {
            let contrast = Double((0..<3).reduce(0) { $0 + abs(Int(bytes[i + $1]) - ground[$1]) }) / 765
            let share = min(1, max(0, (contrast - 0.35) / 0.3))
            for c in 0..<3 { bytes[i + c] = UInt8(Double(ground[c]) + (Double(bytes[i + c]) - Double(ground[c])) * share) }
        }
        return context.makeImage() ?? picture
    }

    /// With the "_" that weren't read. Each letter is a shape of its own, and a "_" is low
    /// and flat. If they don't match one by one, it stays as it was read.
    private func withLows(_ user: String, in line: Line, at box: CGRect) -> String {
        let first = line.words.first.map { $0.box.offsetBy(dx: box.minX - line.box.minX, dy: box.minY - line.box.minY) } ?? box
        var shapes = page.map.shapes(in: CGRect(x: max(48 * pt, first.minX - 3 * pt), y: box.minY - 2 * pt, width: min(first.maxX + 14 * pt, width) - max(48 * pt, first.minX - 3 * pt), height: box.height + 6 * pt).integral)
        guard let tall = shapes.map(\.height).max(), let foot = shapes.map(\.maxY).max() else { return user }
        // The space after it is wider than the one between two letters.
        if let gap = shapes.indices.dropFirst().first(where: { shapes[$0].minX - shapes[$0 - 1].maxX > tall * 0.22 }) { shapes.removeSubrange(gap...) }
        func isLow(_ shape: CGRect) -> Bool { shape.height < tall / 5 && shape.width > tall / 3 && shape.midY > foot - tall / 2 }
        let letters = user.filter { $0 != "_" }
        guard shapes.count(where: { !isLow($0) }) == letters.count else { return user }
        var next = letters.makeIterator()
        let whole = shapes.map { isLow($0) ? "_" : next.next().map(String.init) ?? "" }.joined()
        return whole.count > user.count ? whole : user
    }

    /// Users are always in small letters, with numbers, dots and "_": that tells them from
    /// «Liked by…» in any language.
    static func user(at text: String) -> String? {
        // They have no accents nor capitals: an "ą" is a "q", and an "I" inside is an "l".
        PostParser.latin(text).replacing("ą", with: "q").replacing(#/(?<user>^[a-z0-9._]+)[|I]/#) { $0.user + "l" }.folding(options: .diacriticInsensitive, locale: nil).prefixMatch(of: #/[a-z0-9._]{2,30}(?![\p{Script=Latin}\p{N}._])/#).map { String($0.0) }
    }

    /// The user is written twice, over the photo and before the words, and each is read in two
    /// ways. The one that comes out the most, or else the first. A "_" is easily lost, and never invented.
    private static func agreed(_ users: [String]) -> String {
        func times(_ user: String) -> Int { users.count { letters($0) == letters(user) } }
        guard let best = users.map(times).max(), let user = users.first(where: { times($0) == best }) else { return "" }
        return users.filter { letters($0) == letters(user) }.max { $0.count < $1.count } ?? user
    }

    private static func letters(_ user: String) -> String { InstagramPair.user(user) }

    /// The user at the start of the words and what comes after. A "_" can be read as if a
    /// space followed: knowing who it is, all of it is taken.
    private static func split(_ text: String, by user: String?) -> (user: String, rest: Substring)? {
        if let user, !letters(user).isEmpty {
            var left = letters(user)[...], end = text.startIndex
            while let letter = left.first, end < text.endIndex, text[end] == letter || "._ ".contains(text[end]) {
                if text[end] == letter { left.removeFirst() }
                end = text.index(after: end)
            }
            while end < text.endIndex, "_.".contains(text[end]) { end = text.index(after: end) }
            if left.isEmpty { return (text[..<end].filter { $0 != " " }, text[end...]) }
        }
        return Self.user(at: text).map { ($0, text.dropFirst($0.count)) }
    }

    // MARK: Words

    private func caption(of post: InstagramPage.Post, by user: String?) throws -> Caption? {
        guard post.words.height > 12 * pt else { return nil }
        let found = try lines(Int(post.words.minY)..<Int(post.words.maxY)) { authorsLines($0, by: user) }.map(withNumbers), left = 9 * pt
        let parser = PostParser(image: image, map: page.map, lines: found, read: read)
        let usual = found.map(\.box.height).sorted().dropFirst(found.count / 2).first ?? 0
        let read = parser.rows(found)
        // The words start with who wrote them. Before there can only be who liked it.
        let tops = read.prefix(2).filter { abs($0.box.minX - 12 * pt) < 5 * pt }
        // With several authors, the one who writes can be another.
        let own = tops.first { row in Self.split(row.text, by: user).map { user == nil || Self.letters($0.user) == Self.letters(user!) } ?? false }
        guard let top = own ?? tops.first(where: { Self.user(at: $0.text) != nil }), let first = read.firstIndex(where: { $0.box == top.box }) else { return nil }

        var body: [Line] = [], end: CGFloat?, isCut = false
        for row in read[first...] {
            // «4 hours ago», in gray, and what isn't of this post.
            if let last = body.last, isGray(start: row) || isTitle(row) || row.box.minY - last.box.maxY > usual * 4 { end = row.box.minY; break }
            body.append(row)
            // «… more», in gray too: nothing of the post goes after it.
            isCut = page.map.isGray(CGRect(x: row.box.maxX - row.box.height * 1.6, y: row.box.minY, width: row.box.height * 1.6, height: row.box.height))
            if isCut { break }
        }
        guard let last = body.last else { return nil }
        let written = body.map { parser.withEmojis($0, among: read, from: left, usual: usual) }
        let rows = parser.withEmojiRows(written, from: top.box.minY, to: end ?? post.words.maxY, left: left)
        let again = try writer(at: top)
        guard let (writer, rest) = Self.split(parser.join(rows, upTo: width - 12 * pt), by: own == nil || user == nil ? again : user) else { return nil }
        var text = rest.trimmingCharacters(in: .whitespacesAndNewlines)
        // Closed, only its first line shows, and it says «more» if there's more.
        let isShort = body.count == 1 && last.box.maxX < width - 20 * pt
        let isWhole = !isCut && (end != nil || !post.isCutBelow || isShort || post.words.maxY - last.box.maxY > usual * 4)
        if isCut { text = text.replacing(#/\s*(?:…|\.\s?\.|・・)[\s.…・]*[^.…]*$/#, with: "") }
        return Caption(users: [again, writer].compactMap { $0 }, text: isWhole ? LinkCleaner.clean(PostParser.inOneAlphabet(text)) : text, rows: rows, isWhole: isWhole)
    }

    /// With the numbers of who it mentions. Helped by the language, the last one can pass
    /// for a letter that makes a word: «@ejemplo8», «@ejemplos». Read again as it is, only
    /// the numbers are taken: for the rest, that help is right more often.
    private func withNumbers(_ line: Line) throws -> Line {
        let mentions = line.text.matches(of: PostParser.handle)
        let place = line.box.insetBy(dx: -6 * pt, dy: -3 * pt).intersection(CGRect(x: 0, y: 0, width: width, height: CGFloat(page.map.height))).integral
        guard !mentions.isEmpty, let picture = image.cropping(to: place) else { return line }
        let again = try read(picture).flatMap { $0.text.matches(of: PostParser.handle).map { String($0.1) } }
        var better = line
        // As long as before, so where each word is doesn't change.
        for mention in mentions.reversed() {
            guard let user = again.first(where: { Self.isSame(String(mention.1), but: $0) }) else { continue }
            better.text.replaceSubrange(mention.1.startIndex..<mention.1.endIndex, with: user)
        }
        return better
    }

    /// The same letters, except for some that were a number.
    static func isSame(_ user: String, but numbers: String) -> Bool {
        user != numbers && user.count == numbers.count && zip(user, numbers).allSatisfy { $0 == $1 || $0.isLetter && ("0"..."9").contains($1) }
    }

    /// The author's own lines. With Instagram in Japanese, who liked it and how long ago
    /// made a post in Spanish be read as Japanese, and it lost its accents: «años», «anos».
    private func authorsLines(_ lines: [Line], by user: String?) -> [Line] {
        let first = lines.firstIndex { line in abs(line.box.minX - 12 * pt) < 5 * pt && Self.split(line.text, by: user).map { user == nil || Self.letters($0.user) == Self.letters(user!) } ?? false }
        return Array(lines[(first ?? 0)...].prefix { !isGray(start: $0) })
    }

    /// The user at the start of the words, read as it is. If nothing is read in so little,
    /// with more around it.
    private func writer(at row: Line) throws -> String? {
        // Beside words in Japanese or Chinese, «ejemplo» is read as one of them, «eemplo»: alone.
        let isAbroad = row.text.unicodeScalars.contains { $0.value >= 0x3040 && $0.properties.isAlphabetic }
        let end = isAbroad ? row.words.first.map { $0.box.maxX } ?? width : width - 8 * pt
        for air in [5 * pt, 14 * pt] {
            let place = CGRect(x: 8 * pt, y: row.box.minY - air, width: end - 8 * pt, height: row.box.height + 2 * air).intersection(CGRect(x: 0, y: 0, width: width, height: CGFloat(page.map.height))).integral
            func distance(_ line: Line) -> CGFloat { abs(place.minY + line.box.midY - row.box.midY) }
            guard let picture = image.cropping(to: place), let line = try read(picture).filter({ $0.box.minX < 9 * pt && distance($0) < row.box.height / 2 }).min(by: { distance($0) < distance($1) }) else { continue }
            var text = line.text
            // «ejemplo_ fotos» is one user: a real space is wider.
            if line.words.count > 1, line.words[1].box.minX - line.words[0].box.maxX < line.box.height * 0.12, let space = text.firstIndex(of: " "), text[..<space].hasSuffix("_") { text.remove(at: space) }
            if let user = Self.user(at: text) { return user }
        }
        return nil
    }

    /// «Suggested reels», with its three dots at the other side.
    private func isTitle(_ row: Line) -> Bool {
        let words = row.words.map(\.box).sorted { $0.minX < $1.minX }
        return zip(words, words.dropFirst()).contains { $1.minX - $0.maxX > 60 * pt }
    }

    private func isGray(start row: Line) -> Bool { page.map.isGray(row.words.first?.box ?? row.box) }
}
