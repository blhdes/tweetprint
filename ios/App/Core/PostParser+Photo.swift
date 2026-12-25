import CoreGraphics

nonisolated extension PostParser {
    /// The first tall stretch where most of each row is drawn on.
    /// Text never fills a row like that.
    func findPhoto(below top: CGFloat) -> CGRect? {
        let columns = map.width / 12..<map.width * 11 / 12
        let minimum = map.width / 8, bridge = map.width / 40
        var start: Int?, last = 0
        func isBlank(_ y: Int) -> Bool { map.coverage(row: y, columns) < 0.02 }
        func finish() -> CGRect? {
            guard var start, last - start > minimum else { return nil }
            // White in the photo itself, a screen or a wall: it goes on up to
            // where nothing is drawn. The words are further away.
            while start > Int(top), !isBlank(start - 1) { start -= 1 }
            while last + 1 < map.height, !isBlank(last + 1) { last += 1 }
            // Cut by the edge of the screen, it ends right above the box to
            // answer, which is all one color.
            if let gap = (start..<last).last(where: isBlank), gap > map.height * 3 / 4, last - gap < map.width / 8, map.isFlat(gap + 1..<last, columns) {
                last = (start..<gap).last { !isBlank($0) } ?? last
            }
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
        return finish() ?? darkPhoto(below: top, columns)
    }

    /// A dark photo on a black page doesn't fill its rows, but it leaves none
    /// empty either. Between two lines of text there is always one.
    private func darkPhoto(below top: CGFloat, _ columns: Range<Int>) -> CGRect? {
        var start: Int?, last = 0
        for y in Int(top)...map.height {
            if y < map.height, map.coverage(row: y, columns) >= 0.02 {
                if start == nil { start = y }
                last = y
            } else if let first = start, y == map.height || y - last > map.width / 150 {
                if last - first > map.width / 4 {
                    let inked = (0..<map.width).filter { map.coverage(column: $0, first..<last) > 0.05 }
                    guard let x0 = inked.first, let x1 = inked.last, x1 - x0 > map.width / 3 else { return nil }
                    return CGRect(x: x0, y: first, width: x1 - x0 + 1, height: last - first + 1)
                }
                start = nil
            }
        }
        return nil
    }
}
