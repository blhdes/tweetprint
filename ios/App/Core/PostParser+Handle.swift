import CoreGraphics

nonisolated extension PostParser {
    /// Vision takes a "_" for a gap ("@ ejemplo 1") or loses it, and an "o" for a
    /// zero or the other way round. Each letter is a shape of its own, so the
    /// drawing says: a "_" is low and flat, and a zero is as tall as a capital.
    func wholeHandle(_ author: Author, at box: CGRect) throws -> String {
        let first = Self.latin(author.handle)
        // On the post's own page nothing else is on the row: what comes after a
        // gap is still the handle.
        let isAlone = author.after.allSatisfy { $0.isLetter || $0.isNumber || " _".contains($0) }
        let letters = Self.latin(author.handle + (isAlone ? author.after : "")).filter { !" _".contains($0) }
        // Vision's box can be off by a letter, at either end, and it can hold a
        // bit of the name above.
        let row = isAlone ? author.boxes.last ?? box : box
        let start = Int(max(box.minX - 6, (author.avatar?.maxX ?? 0) + 2)), end = min(map.width, Int(row.maxX + box.height * 1.5))
        guard start < end else { return first }
        var top = Int(box.midY)
        while top > max(1, Int(box.minY) - 4), (start..<end).contains(where: { map.isInk($0, top - 1) }) { top -= 1 }
        let bottom = min(map.height, Int(box.maxY) + 4)
        guard let drawn = DrawnHandle(map.shapes(in: CGRect(x: start, y: top, width: end - start, height: bottom - top)), from: box.minX + box.height / 2) else { return first }
        // If two touch, leave it.
        if drawn.letters <= letters.count { return drawn.written(letters, instead: first) }
        // There are more than what was read: it stopped at a "_". Up to the first real gap,
        // it's all the handle.
        guard let all = DrawnHandle(map.shapes(in: CGRect(x: start, y: top, width: Int(width * 0.97) - start, height: bottom - top)), from: box.minX + box.height / 2), all.letters > letters.count else { return first }
        for air in [0.35, 0.6] as [CGFloat] {
            let place = CGRect(x: all.box.minX, y: box.minY, width: all.box.width, height: box.height).insetBy(dx: -box.height * 0.4, dy: -box.height * air)
            guard let picture = image.cropping(to: place.intersection(CGRect(x: 0, y: 0, width: width, height: CGFloat(map.height))).integral) else { continue }
            let again = Self.latin(try read(picture).map(\.text).joined()).drop { $0 != "@" }.filter { !"@ _".contains($0) }
            // Not the ones X itself cuts: "@example…".
            if again.count == all.letters, again.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }), again.first == letters.first { return all.written(again, instead: first) }
        }
        // Read in two pieces, each one right.
        let pieces = Self.latin(author.handle + author.after.prefix { $0.isLetter || $0.isNumber || " _".contains($0) }).filter { !" _".contains($0) }
        return pieces.count >= all.letters ? all.written(String(pieces.prefix(all.letters)), instead: first) : first
    }

    /// The shapes of a handle, one per letter, after the "@".
    private struct DrawnHandle {
        let at: CGRect, shapes: [CGRect]

        /// `start` is about where the "@" is: what ends before it is of the name.
        init?(_ found: [CGRect], from start: CGFloat) {
            var found = found
            while let first = found.first, first.height > 0 {
                let gap = found.indices.dropFirst().first { found[$0].minX - found[$0 - 1].maxX > first.height * 0.3 }
                if let gap, found[gap].minX < start { found.removeSubrange(..<gap); continue }
                (at, shapes) = (first, Array(found[1..<(gap ?? found.count)]))
                return
            }
            return nil
        }

        var box: CGRect { shapes.reduce(at) { $0.union($1) } }
        var letters: Int { shapes.count { !isLow($0) } }
        private func isLow(_ shape: CGRect) -> Bool { shape.height < at.height / 5 && shape.width > at.height / 3 && shape.midY > at.midY }

        /// `letters` with each "_" where it's drawn, or `first` if that isn't better.
        func written(_ letters: String, instead first: String) -> String {
            guard self.letters == letters.count else { return first }
            var next = letters.makeIterator()
            let whole = String(shapes.compactMap { shape -> Character? in
                guard !isLow(shape) else { return "_" }
                guard let letter = next.next() else { return nil }
                guard "oO0".contains(letter) else { return letter }
                // An "o" is about 0.67 of the "@", in X's font and in Apple's; a zero, 0.92.
                guard shape.height / at.height > 0.8 else { return "o" }
                return letter == "o" ? "0" : letter
            })
            // A "j" can touch the "_" before it, and then the two are one shape.
            func lows(_ text: String) -> Int { text.count { $0 == "_" } }
            return lows(whole) < lows(first) || whole.count > 15 ? first : whole
        }
    }

    /// With the numbers of who it mentions. Helped by the language, the last one can pass
    /// for a letter that makes a word: «@ejemplo8», «@ejemplos». Read again as it is, only
    /// the numbers are taken: for the rest, that help is right more often.
    func withNumbers(_ line: Line) throws -> Line {
        let mentions = line.text.matches(of: Self.handle), pt = width / 390
        let place = line.box.insetBy(dx: -6 * pt, dy: -3 * pt).intersection(CGRect(x: 0, y: 0, width: width, height: CGFloat(map.height))).integral
        guard !mentions.isEmpty, let picture = image.cropping(to: place) else { return line }
        let again = try read(picture).flatMap { $0.text.matches(of: Self.handle).map { String($0.1) } }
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

    /// X's zero has a line across, an "l" can pass for a line, and some Russian
    /// letters look like ours.
    static func latin(_ text: String) -> String {
        String(text.map { lookalikes[$0] ?? $0 })
    }

    /// A loose "A" can come out as the Russian one. It looks the same, but the
    /// wall's search wouldn't find it. Words that are really in Russian stay.
    static func inOneAlphabet(_ text: String) -> String {
        func isRussian(_ letter: Character) -> Bool { letter.unicodeScalars.contains { (0x400...0x4FF).contains($0.value) } }
        guard text.count(where: isRussian) * 4 < text.count(where: \.isLetter) else { return text }
        return text.replacing(#/[\u{400}-\u{4FF}]+/#) { word in word.0.allSatisfy { lookalikes[$0] != nil } ? latin(String(word.0)) : String(word.0) }
    }

    private static let lookalikes: [Character: Character] = [
        "Ø": "0", "ø": "0", "|": "l", "А": "A", "В": "B", "Е": "E", "К": "K", "М": "M", "Н": "H", "О": "O", "Р": "P", "С": "C", "Т": "T", "У": "Y", "Х": "X",
        "а": "a", "е": "e", "о": "o", "р": "p", "с": "c", "у": "y", "х": "x",
    ]
}
