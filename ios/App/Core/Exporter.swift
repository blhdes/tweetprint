import SwiftUI
import UniformTypeIdentifiers

/// Makes the file that gets shared: a PNG for the phone, a PDF for paper.
@MainActor enum Exporter {
    struct Failed: Error {}

    static func export(_ canvas: PostCanvas, to url: URL) throws {
        if canvas.format == .print { return try sheets([canvas], to: url) }
        guard let file = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { throw Failed() }
        CGImageDestinationAddImage(file, try image(canvas), nil)
        guard CGImageDestinationFinalize(file) else { throw Failed() }
    }

    static func image(_ canvas: PostCanvas) throws -> CGImage {
        let size = canvas.format.size
        guard let context = CGContext(
            data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { throw Failed() }
        draw(canvas, in: CGRect(origin: .zero, size: size), context)
        guard let image = context.makeImage() else { throw Failed() }
        return image
    }

    /// Several tweets on A4 pages, all the pieces the same size and with no
    /// space between them, so a few straight cuts separate them.
    static func sheets(_ canvases: [PostCanvas], to url: URL) throws {
        let grid = Grid(for: canvases.count)
        var page = CGRect(origin: .zero, size: PageFormat.print.size)
        guard let context = CGContext(url as CFURL, mediaBox: &page, nil) else { throw Failed() }
        let piece = CGSize(width: page.width / CGFloat(grid.columns), height: page.height / CGFloat(grid.rows))
        for start in stride(from: 0, to: canvases.count, by: grid.columns * grid.rows) {
            context.beginPDFPage(nil)
            for (i, canvas) in canvases[start..<min(start + grid.columns * grid.rows, canvases.count)].enumerated() {
                var canvas = canvas
                canvas.shape = piece.height / piece.width
                let (column, row) = (i % grid.columns, i / grid.columns)
                let origin = CGPoint(x: CGFloat(column) * piece.width, y: page.height - CGFloat(row + 1) * piece.height)
                draw(canvas, in: CGRect(origin: origin, size: piece), context)
            }
            context.endPDFPage()
        }
        context.closePDF()
    }

    private static func draw(_ canvas: PostCanvas, in box: CGRect, _ context: CGContext) {
        let scale = box.width / PostCanvas.width
        context.saveGState()
        context.translateBy(x: box.minX, y: box.minY)
        context.scaleBy(x: scale, y: scale)
        ImageRenderer(content: canvas).render(rasterizationScale: scale) { _, draw in draw(context) }
        context.restoreGState()
    }

    /// As few pieces as needed, so the words are as big as they can be.
    struct Grid {
        let columns: Int
        let rows: Int

        init(for count: Int) {
            (columns, rows) = switch count {
            case ...1: (1, 1)
            case 2: (1, 2)
            case 3...4: (2, 2)
            case 5...6: (2, 3)
            case 7...8: (2, 4)
            default: (3, 4)
            }
        }
    }
}
