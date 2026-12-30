import CoreGraphics

/// Where each thing is in a screenshot of Instagram, from the pixels alone. Its posts have
/// no "@" and no whole date, but they're always built the same: a row with who wrote it,
/// the photo from edge to edge, and the row of the heart and the bookmark. Measured on
/// 14 real posts, in points of the iPhone.
nonisolated struct InstagramPage {
    struct Post {
        /// The row above the photo. Nil if it's off the screen, or drawn over a video.
        var header: CGRect?
        /// Only if all of it is on the screen.
        var photo: CGRect?
        /// The heart, the bookmark and what's between them.
        let buttons: CGRect
        /// Where its words may go: down to the next post or to the bar at the foot.
        var words: CGRect
        /// The words end where the screen does, and not before.
        var isCutBelow = false
    }

    /// With Instagram's own background.
    let map: PixelMap
    /// Pixels in a point.
    let pt: CGFloat
    private(set) var posts: [Post] = []

    init?(_ seen: PixelMap) {
        let points = seen.width >= 1080 ? 3 : [750, 828].contains(seen.width) ? 2 : CGFloat(seen.width) / 390
        for page in seen.pages {
            let map = seen.over(page), found = Finder(map: map, pt: points).posts()
            guard !found.isEmpty else { continue }
            (self.map, pt, posts) = (map, points, found)
            return
        }
        return nil
    }

    private struct Finder {
        let map: PixelMap
        let pt: CGFloat
        var width: CGFloat { CGFloat(map.width) }
        var height: CGFloat { CGFloat(map.height) }

        func posts() -> [Post] {
            let rows = buttons()
            guard !rows.isEmpty else { return [] }
            let menus = headers()
            // The bar at the foot floats over the page, and only in a whole screenshot.
            let foot = height > width * 1.9 ? height - 84 * pt : height
            return rows.enumerated().map { i, row in
                let ceiling = i > 0 ? rows[i - 1].maxY : 0
                let end = min(rows.dropFirst(i + 1).first?.minY ?? foot, menus.first { $0.minY > row.maxY }?.minY ?? foot, nextPhoto(below: row.maxY), foot)
                var post = Post(buttons: row, words: CGRect(x: 0, y: row.maxY, width: width, height: max(0, end - row.maxY)), isCutBelow: end == foot)
                post.header = menus.last { $0.minY >= ceiling && $0.maxY < row.minY }
                let bottom = (row.midY - (hasDots(above: row) ? 42 : 24) * pt).rounded()
                // From 1.91 wide by 1 tall to 3 by 4.
                if let top = post.header?.maxY, (0.5...1.36).contains((bottom - top) / width) { post.photo = CGRect(x: 0, y: top, width: width, height: bottom - top) }
                return post
            }
        }

        /// The heart is always 24 points from the left and the bookmark from the right, at
        /// the same height, and nothing touches the edges.
        private func buttons() -> [CGRect] {
            let hearts = runs(8 * pt..<41 * pt), marks = runs(width - 41 * pt..<width - 8 * pt)
            return hearts.compactMap { rows -> CGRect? in
                let tall = CGFloat(rows.count) / pt
                guard (16...25).contains(tall), let mark = marks.first(where: { abs(middle($0) - middle(rows)) < 3 * pt && (16...25).contains(CGFloat($0.count) / pt) }),
                      let heart = box(8 * pt..<41 * pt, rows), let bookmark = box(width - 41 * pt..<width - 8 * pt, mark),
                      abs(heart.midX - 24 * pt) < 3 * pt, (18...26).contains(heart.width / pt),
                      abs(width - 24 * pt - bookmark.midX) < 3 * pt, (13...22).contains(bookmark.width / pt),
                      isBlank(0..<7 * pt, rows), isBlank(width - 7 * pt..<width, rows),
                      // A heart ends in a point.
                      let point = box(8 * pt..<41 * pt, rows.upperBound - max(2, rows.count / 9)..<rows.upperBound), point.width < heart.width * 0.55
                else { return nil }
                return heart.union(bookmark)
            }
        }

        /// The row of who wrote it is 54 points tall. At its right it has the menu (two
        /// lines, or three dots) and at its left a round picture and a name.
        private func headers() -> [CGRect] {
            let strip = width - 38 * pt..<width - 8 * pt
            var out: [CGRect] = []
            for rows in runs(strip, joining: 7 * pt) {
                let middle = middle(rows), top = (middle - 27 * pt).rounded(), all = Int(max(0, top + 4 * pt))..<Int(min(height, top + 50 * pt))
                guard (2...13).contains(CGFloat(rows.count) / pt), top > -20 * pt, top + 54 * pt < height, let menu = box(strip, rows),
                      (12...25).contains(menu.width / pt), abs(width - 22 * pt - menu.midX) < 5 * pt,
                      isBlank(0..<5 * pt, all), isBlank(width - 6 * pt..<width, all), isBlank(47.5 * pt..<51 * pt, all),
                      let face = box(5 * pt..<47.5 * pt, all), face.width > 24 * pt, face.height > 24 * pt,
                      box(52 * pt..<62 * pt, all) != nil
                else { continue }
                out.append(CGRect(x: 0, y: top, width: width, height: 54 * pt))
            }
            return out
        }

        /// A video has no row above: who made it is written over it.
        private func nextPhoto(below top: CGFloat) -> CGFloat {
            let tall = Int(20 * pt), left = columns(0..<6 * pt), right = columns(width - 6 * pt..<width)
            var start = 0, run = 0
            for y in Int(top)..<map.height {
                if left.allSatisfy({ map.isInk($0, y) }) || right.allSatisfy({ map.isInk($0, y) }) {
                    if run == 0 { start = y }
                    run += 1
                    if run == tall { return CGFloat(start) }
                } else { run = 0 }
            }
            return .infinity
        }

        /// The dots of several photos, alone in their row.
        private func hasDots(above row: CGRect) -> Bool {
            let band = Int(row.midY - 40 * pt)..<Int(row.midY - 26 * pt)
            guard band.lowerBound >= 0 else { return false }
            return isBlank(0..<width * 0.3, band) && isBlank(width * 0.7..<width, band) && !isBlank(width * 0.3..<width * 0.7, band)
        }

        // MARK: Pixels

        private func columns(_ span: Range<CGFloat>) -> Range<Int> { max(0, Int(span.lowerBound))..<min(map.width, Int(span.upperBound)) }
        private func middle(_ rows: Range<Int>) -> CGFloat { CGFloat(rows.lowerBound + rows.upperBound) / 2 }
        private func isBlank(_ span: Range<CGFloat>, _ rows: Range<Int>) -> Bool {
            !rows.contains { y in columns(span).contains { map.isInk($0, y) } }
        }

        /// The stretches of rows with something drawn between these columns.
        private func runs(_ span: Range<CGFloat>, joining gap: CGFloat = 0) -> [Range<Int>] {
            let columns = columns(span)
            return (0..<map.height).reduce(into: []) { out, y in
                guard columns.contains(where: { map.isInk($0, y) }) else { return }
                if let last = out.last, CGFloat(y - last.upperBound) <= gap { out[out.count - 1] = last.lowerBound..<y + 1 } else { out.append(y..<y + 1) }
            }
        }

        private func box(_ span: Range<CGFloat>, _ rows: Range<Int>) -> CGRect? {
            let rows = rows.clamped(to: 0..<map.height), inked = columns(span).filter { x in rows.contains { map.isInk(x, $0) } }
            guard let left = inked.first, let right = inked.last, let top = rows.first(where: { y in (left...right).contains { map.isInk($0, y) } }),
                  let bottom = rows.last(where: { y in (left...right).contains { map.isInk($0, y) } }) else { return nil }
            return CGRect(x: left, y: top, width: right - left + 1, height: bottom - top + 1)
        }
    }
}
