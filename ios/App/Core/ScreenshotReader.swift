import CoreGraphics
import Foundation
import Vision

/// What was found in a screenshot of a post. Rectangles are in pixels.
nonisolated struct Reading: @unchecked Sendable {
    var text = ""
    var name = ""
    /// Without the "@".
    var handle = ""
    /// Next to the name, if the account is verified.
    var badge: Badge?
    var avatar: CGImage?
    var photo: CGImage?
    /// The parts of the screenshot that stay; the rest fades away.
    var kept: [CGRect] = []
    /// Which of those are pictures.
    var avatarBox: CGRect?
    var photoBox: CGRect?
    var background = CGColor(red: 1, green: 1, blue: 1, alpha: 1)
    /// It has everything a post has. Pictures the person picks are read anyway.
    var isPost = false
    /// From Instagram: the photo leads, and the author is a user without a name.
    var isInstagram = false
    /// The words Instagram cuts with a «… more», as far as they can be read. They aren't in
    /// `text`: a sentence left halfway isn't what the author wrote. With them, another
    /// screenshot with all the words can be known to be of the same post.
    var opening = ""
}

/// Turns a screenshot of a post into its words, its author and its pictures.
/// Everything happens on the device: Apple's Vision reads the text, and the
/// position of each line says what it is (above the text, the author; below,
/// the date and the counters, which are left out).
nonisolated enum ScreenshotReader {
    struct Line {
        var text: String
        var box: CGRect
        /// Where the last word sits, to tell a badge from a letter.
        var lastWord: CGRect?
        /// Where the "@handle" sits, if there is one.
        var handle: CGRect?
        /// Where its words are, if it also has emojis: they have colors of their own.
        var plain: CGRect?
        /// Where each word is, to know which ones were an emoji and between which two
        /// there's one: see `withEmojis`.
        var words: [Piece] = []

        /// Mentions are read better before: with the language set, "@ejemplo"
        /// comes out as "@elemplo".
        func withMentions(from others: [Line]) -> Line {
            guard let other = others.first(where: { $0.box.insetBy(dx: 0, dy: $0.box.height / 4).intersects(box) && $0.text.contains(PostParser.handle) }) else { return self }
            let mine = text.matches(of: PostParser.handle), theirs = other.text.matches(of: PostParser.handle)
            guard !mine.isEmpty, mine.count == theirs.count else { return self }
            var line = self
            for (a, b) in zip(mine, theirs).reversed() {
                let start = text.distance(from: text.startIndex, to: a.range.lowerBound)
                line.words = line.pieces(changing: start..<start + a.output.0.count, by: b.output.0.count - a.output.0.count)
                line.text.replaceSubrange(a.range, with: b.output.0)
            }
            return line
        }

        func moved(down y: CGFloat) -> Line {
            Line(text: text, box: box.offsetBy(dx: 0, dy: y), lastWord: lastWord?.offsetBy(dx: 0, dy: y), handle: handle?.offsetBy(dx: 0, dy: y),
                 words: words.map { Piece(place: $0.place, box: $0.box.offsetBy(dx: 0, dy: y), isMark: $0.isMark, isLoose: $0.isLoose) })
        }
    }

    static func read(_ image: CGImage, cpuOnly: Bool = false) throws -> Reading {
        guard let map = PixelMap(image) else { return Reading(text: try recognize(image, cpuOnly: cpuOnly).map(\.text).joined(separator: "\n")) }
        // Instagram's are known by how they're built, without reading them.
        if let page = InstagramPage(map) {
            let parser = InstagramParser(image: image, page: page, lines: { try lines(of: image, page.map, $0, cpuOnly: cpuOnly, inTheLanguageOf: $1) }) { try recognize($0, cpuOnly: cpuOnly, corrected: false) }
            if let reading = try parser.parse() { return reading }
        }
        return try PostParser(image: image, map: map, lines: lines(of: image, map, 0..<map.height, cpuOnly: cpuOnly)) { try recognize($0, cpuOnly: cpuOnly, corrected: false) }.parse()
    }

    /// What's written in these rows. `own` leaves only the lines that say in which language
    /// it's read: what the app writes around them can be in another.
    private static func lines(of image: CGImage, _ map: PixelMap, _ rows: Range<Int>, cpuOnly: Bool, inTheLanguageOf own: ([Line]) -> [Line] = { $0 }) throws -> [Line] {
        // Vision skips whole lines in a tall image, so it reads it in strips.
        // One that came through a chat has tiny letters: bigger, it misses less.
        let strips = map.strips(of: rows), small = image.width < 900
        func readAll(in languages: [String]? = nil) throws -> [Line] {
            try strips.flatMap { rows -> [Line] in
                let strip = CGRect(x: 0, y: rows.lowerBound, width: image.width, height: rows.count)
                guard let piece = image.cropping(to: strip) else { return [] }
                return try recognize(piece, scale: small ? 2 : 1, cpuOnly: cpuOnly, languages: languages).map { $0.moved(down: strip.minY) }
            }
        }
        let lines = try readAll()
        // Each line guesses its own language, and a short one with a mention
        // can pass for English. Knowing the language, it no longer does.
        guard let languages = languages(of: own(lines)) else { return lines }
        return try readAll(in: languages).map { $0.withMentions(from: lines) }
    }

    /// Only for the ones that don't use the Latin alphabet.
    private static func languages(of lines: [Line]) -> [String]? {
        let text = lines.map(\.text).joined()
        func many(_ letters: ClosedRange<UInt32>) -> Bool { text.unicodeScalars.count { letters.contains($0.value) } >= 4 }
        if many(0x3040...0x30FF) { return ["ja-JP", "en-US"] }
        if many(0xAC00...0xD7AF) { return ["ko-KR", "en-US"] }
        return many(0x4E00...0x9FFF) ? ["zh-Hans", "zh-Hant", "en-US"] : nil
    }

    /// A quick look, about ten times faster than reading: every post has an "@". What
    /// doesn't pass here is never read, and nobody would know. In a whole page it skips
    /// small gray words now and then, more so among Chinese or Japanese ones, and in a
    /// third of it it doesn't: first by thirds, and then whole, just in case.
    static func mayHoldPost(_ image: CGImage) throws -> Bool {
        // Instagram's have no "@", but they're known by how they're built.
        if let map = PixelMap(image), InstagramPage(map) != nil { return true }
        let third = image.height / 3, extra = image.width / 20
        // Each one goes a bit into the one before, so that no line is cut in two.
        let thirds = (0..<3).lazy.compactMap { image.cropping(to: CGRect(x: 0, y: max(0, $0 * third - extra), width: image.width, height: third + extra)) }
        return try thirds.contains { try quickLook($0).contains { isFromPost($0.text) } }
            || quickLook(image).contains { isFromPost($0.text) || $0.isOnTop && PostParser.titles.contains($0.text) }
    }

    private static func isFromPost(_ text: String) -> Bool { text.contains(PostParser.handle) || PostParser.isDate(text) }

    private static func quickLook(_ image: CGImage) throws -> [(text: String, isOnTop: Bool)] {
        try Patience.recognize(image, cpuOnly: false) { request in
            request.recognitionLevel = .fast
            request.usesLanguageCorrection = false
        }.compactMap {
            // From 0 to 1, from the bottom left corner.
            let isOnTop = $0.boundingBox.minY > 0.88 && abs($0.boundingBox.midX - 0.5) < 0.03
            return $0.topCandidates(1).first.map { ($0.string, isOnTop) }
        }
    }

    /// Reading takes a moment, so it happens away from the screen's thread. And
    /// it can wait long for Vision, so it doesn't take up one of the few
    /// threads that all the async work shares.
    static func readInBackground(_ image: CGImage) async throws -> Reading { try await away { try read(image) } }

    static func away<Answer: Sendable>(_ work: @escaping @Sendable () throws -> Answer) async throws -> Answer {
        try await withCheckedThrowingContinuation { answer in
            DispatchQueue.global(qos: .userInitiated).async { answer.resume(with: Result { try autoreleasepool { try work() } }) }
        }
    }

    /// Names are read as they are: correcting them turns "IA" into "lA".
    private static func recognize(_ image: CGImage, scale: Int = 1, cpuOnly: Bool, corrected: Bool = true, languages: [String]? = nil) throws -> [Line] {
        let picture = scale == 1 ? image : enlarged(image, scale)
        let found = try Patience.recognize(picture, cpuOnly: cpuOnly) { request in
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = corrected
            if let languages { request.recognitionLanguages = languages } else { request.automaticallyDetectsLanguage = true }
        }
        let (w, h) = (CGFloat(image.width), CGFloat(image.height))
        return found.compactMap { found in
            guard let best = found.topCandidates(1).first else { return nil }
            // Vision counts from 0 to 1, from the bottom left corner.
            func pixels(_ b: CGRect) -> CGRect { CGRect(x: b.minX * w, y: (1 - b.maxY) * h, width: b.width * w, height: b.height * h) }
            let text = best.string
            func place(_ range: Range<String.Index>) -> CGRect? { (try? best.boundingBox(for: range)).map { pixels($0.boundingBox) } }
            return Line(
                // "IA" is often read as "lA": no word starts like that.
                text: text.replacing(#/(^|[\s("«¿¡])l(?=[A-ZÁÉÍÓÚÑ])/#) { "\($0.1)I" },
                box: pixels(found.boundingBox),
                lastWord: text.lastIndex(of: " ").flatMap { place(text.index(after: $0)..<text.endIndex) },
                handle: text.firstMatch(of: PostParser.handle).flatMap { place($0.range) },
                words: Line.pieces(of: text, at: place))
        }
        .sorted { $0.box.minY < $1.box.minY }
    }

    private static func enlarged(_ image: CGImage, _ scale: Int) -> CGImage {
        let (w, h) = (image.width * scale, image.height * scale)
        guard let context = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return image }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return context.makeImage() ?? image
    }
}
