import SwiftUI
import UniformTypeIdentifiers

/// Makes the file that gets shared: a PNG for the phone, a PDF for paper.
@MainActor enum Exporter {
    struct Failed: Error {}

    static func export(_ canvas: PostCanvas, to url: URL) throws {
        let size = canvas.format.size
        var box = CGRect(origin: .zero, size: size)
        let isPDF = canvas.format == .print
        let context = isPDF
            ? CGContext(url as CFURL, mediaBox: &box, nil)
            : CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        guard let context else { throw Failed() }

        if isPDF { context.beginPDFPage(nil) }
        let scale = size.width / PostCanvas.width
        context.scaleBy(x: scale, y: scale)
        ImageRenderer(content: canvas).render(rasterizationScale: scale) { _, draw in draw(context) }
        if isPDF {
            context.endPDFPage()
            context.closePDF()
            return
        }
        guard let image = context.makeImage(),
              let file = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw Failed() }
        CGImageDestinationAddImage(file, image, nil)
        guard CGImageDestinationFinalize(file) else { throw Failed() }
    }
}
