import CoreGraphics

nonisolated extension PostParser {
    /// "ejemplo1" is sometimes read as "ejempl01". On its own there is no
    /// telling an "o" from a zero, but a zero is as tall as a capital.
    func fixZeros(in handle: String, at box: CGRect, after left: CGFloat) -> String {
        guard handle.contains(where: { "oO0".contains($0) }) else { return handle }
        // Vision's box can be off by a letter, at either end.
        let start = Int(max(box.minX - 6, left + 2)), end = Int(box.maxX + box.height)
        let area = CGRect(x: start, y: max(0, Int(box.minY) - 4), width: min(map.width, end) - start, height: Int(box.height) + 8)
        let shapes = map.shapes(in: area).prefix(handle.count + 1)
        // One per letter, starting with the "@". If two touch, leave it.
        guard shapes.count == handle.count + 1, let at = shapes.first?.height, at > 0,
              zip(shapes, shapes.dropFirst()).allSatisfy({ $1.minX - $0.maxX < box.height / 4 }) else { return handle }
        return String(zip(handle, shapes.dropFirst()).map { letter, shape in
            guard "oO0".contains(letter) else { return letter }
            // An "o" is about 0.67 of the "@", in X's font and in Apple's; a zero, 0.92.
            guard shape.height / at > 0.8 else { return "o" }
            return letter == "o" ? "0" : letter
        })
    }
}
