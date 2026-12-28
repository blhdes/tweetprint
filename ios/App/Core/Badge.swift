import CoreGraphics
import Foundation

/// The badge of a verified account. It's only there if it was in the screenshot:
/// nobody can add one. The pictures are X's official files (Badges/SOURCE.md).
nonisolated enum Badge: String, Codable, CaseIterable, Sendable {
    case blue, business, government

    var picture: CGImage? { Self.pictures[self] }
    private static let pictures: [Badge: CGImage] = Dictionary(uniqueKeysWithValues: allCases.compactMap { badge in
        guard let file = Bundle.main.url(forResource: "badge-\(badge.rawValue)", withExtension: "png"),
              let data = FileManager.default.contents(atPath: file.path), let picture = CGImage.decode(data) else {
            print("Badge: the picture of \(badge.rawValue) isn't in the app")
            return nil
        }
        return (badge, picture)
    })
}

/// Tells a badge from everything else that can follow a name: emojis, the logo of a
/// company. The color says which one it could be, and the shape has to be the same as
/// the official one, with the hole of its check.
nonisolated struct BadgeShape {
    /// Cells on each side of the drawing that's compared.
    private static let side = 20
    /// In 60 real screenshots, the badges got 0.93 or more, and the rest 0.56 or less.
    private static let alike = 0.85

    let badge: Badge
    let box: CGRect

    /// Looks at one piece of the row of the name.
    init?(_ columns: Range<Int>, _ rows: Range<Int>, of map: PixelMap) {
        guard let badge = Badge.allCases.max(by: { Self.count($0, columns, rows, map) < Self.count($1, columns, rows, map) }),
              let shape = Self.shapes[badge] else { return nil }
        let across = columns.filter { x in rows.contains { map.isBadge(badge, x, $0) } }
        let down = rows.filter { y in columns.contains { map.isBadge(badge, $0, y) } }
        guard let left = across.first, let right = across.last, let top = down.first, let bottom = down.last else { return nil }
        let width = right - left + 1, height = bottom - top + 1
        // How tall it has to be. With the post scrolled a bit, the top bar can hide its upper part.
        let whole = Double(width) * shape.ratio, isCut = Double(height) < whole * 0.9
        guard width >= 10, Double(height) > whole * 0.6, Double(height) < whole * 1.1 else { return nil }
        let tall = isCut ? Int(whole.rounded()) : height
        var same = 0, seen = 0
        for row in 0..<Self.side {
            let y = bottom + 1 - tall + (row * 2 + 1) * tall / (Self.side * 2)
            guard y >= top else { continue }
            for column in 0..<Self.side {
                seen += 1
                if map.isBadge(badge, left + (column * 2 + 1) * width / (Self.side * 2), y) == shape.cells[row * Self.side + column] { same += 1 }
            }
        }
        guard Double(same) >= Double(seen) * Self.alike else { return nil }
        self.badge = badge
        box = CGRect(x: left, y: top, width: width, height: height)
    }

    private static func count(_ badge: Badge, _ columns: Range<Int>, _ rows: Range<Int>, _ map: PixelMap) -> Int {
        columns.reduce(0) { sum, x in sum + rows.count { map.isBadge(badge, x, $0) } }
    }

    /// Which cells are painted in each official badge, without the margin around it,
    /// and its height for each unit of width.
    private static let shapes: [Badge: (cells: [Bool], ratio: Double)] = Dictionary(uniqueKeysWithValues: Badge.allCases.compactMap { badge in
        guard let picture = badge.picture else { return nil }
        let (w, h) = (picture.width, picture.height)
        var alpha = [UInt8](repeating: 0, count: w * h)
        let drawn = alpha.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue) else { return false }
            context.draw(picture, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        let across = (0..<w).filter { x in (0..<h).contains { alpha[$0 * w + x] > 127 } }
        let down = (0..<h).filter { y in (0..<w).contains { alpha[y * w + $0] > 127 } }
        guard drawn, let left = across.first, let right = across.last, let top = down.first, let bottom = down.last else { return nil }
        let width = right - left + 1, height = bottom - top + 1
        let cells = (0..<side * side).map { i in
            alpha[(top + (i / side * 2 + 1) * height / (side * 2)) * w + left + (i % side * 2 + 1) * width / (side * 2)] > 127
        }
        return (badge, (cells, Double(height) / Double(width)))
    })
}
