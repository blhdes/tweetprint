import CoreGraphics

nonisolated extension PostParser {
    /// Vision takes a "_" for a gap ("@ ejemplo 1") or loses it, and an "o" for a
    /// zero or the other way round. Each letter is a shape of its own, so the
    /// drawing says: a "_" is low and flat, and a zero is as tall as a capital.
    func wholeHandle(_ author: Author, at box: CGRect) -> String {
        let read = Self.latin(author.handle)
        // On the post's own page nothing else is on the row: what comes after a
        // gap is still the handle.
        let isAlone = author.after.allSatisfy { $0.isLetter || $0.isNumber || " _".contains($0) }
        let letters = Self.latin(author.handle + (isAlone ? author.after : "")).filter { !" _".contains($0) }
        // Vision's box can be off by a letter, at either end, and it can hold a
        // bit of the name above.
        let row = isAlone ? author.boxes.last ?? box : box
        let start = Int(max(box.minX - 6, (author.avatar?.maxX ?? 0) + 2)), end = min(map.width, Int(row.maxX + box.height * 1.5))
        guard start < end else { return read }
        var top = Int(box.midY)
        while top > max(1, Int(box.minY) - 4), (start..<end).contains(where: { map.isInk($0, top - 1) }) { top -= 1 }
        var shapes = map.shapes(in: CGRect(x: start, y: top, width: end - start, height: min(map.height, Int(box.maxY) + 4) - top))
        guard let at = shapes.first, at.height > 0 else { return read }
        if let gap = shapes.indices.dropFirst().first(where: { shapes[$0].minX - shapes[$0 - 1].maxX > at.height * 0.3 }) { shapes.removeSubrange(gap...) }
        func isLow(_ shape: CGRect) -> Bool { shape.height < at.height / 5 && shape.width > at.height / 3 && shape.midY > at.midY }
        // One per letter, after the "@". If two touch, leave it.
        guard shapes.dropFirst().count(where: { !isLow($0) }) == letters.count else { return read }
        var next = letters.makeIterator()
        let whole = String(shapes.dropFirst().compactMap { shape -> Character? in
            guard !isLow(shape) else { return "_" }
            guard let letter = next.next() else { return nil }
            guard "oO0".contains(letter) else { return letter }
            // An "o" is about 0.67 of the "@", in X's font and in Apple's; a zero, 0.92.
            guard shape.height / at.height > 0.8 else { return "o" }
            return letter == "o" ? "0" : letter
        })
        // A "j" can touch the "_" before it, and then the two are one shape.
        func lows(_ text: String) -> Int { text.count { $0 == "_" } }
        return lows(whole) < lows(read) || whole.count > 15 ? read : whole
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
