import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

nonisolated extension CGImage {
    /// Any screenshot fits, also an iPad's. A photo from the camera can have
    /// six times more pixels, and iOS would close the share menu.
    private static let most = 8_000_000

    static func decode(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        var options: [CFString: Any] = [:]
        if let about = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
           let width = about[kCGImagePropertyPixelWidth] as? Int, let height = about[kCGImagePropertyPixelHeight] as? Int,
           let part = [1, 2, 4, 8].first(where: { width * height / ($0 * $0) <= most }), part > 1 {
            // One pixel out of 2, 4 or 8: the big one is never in memory.
            options[kCGImageSourceSubsampleFactor] = part
        }
        return CGImageSourceCreateImageAtIndex(source, 0, options as CFDictionary)
    }

    /// The same picture, even if it was cut a few pixels off or compressed again.
    func looksLike(_ other: CGImage) -> Bool {
        let shape = Double(width) / Double(height), otherShape = Double(other.width) / Double(other.height)
        guard abs(shape / otherShape - 1) < 0.03, let mine = tiny, let theirs = other.tiny else { return false }
        return zip(mine, theirs).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) } < mine.count * 4
    }

    private var tiny: [UInt8]? {
        let side = 32
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            else { return false }
            context.interpolationQuality = .high
            context.draw(self, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        return drawn ? bytes : nil
    }

    func encoded(as type: UTType, quality: Double = 0.95) -> Data? {
        let data = NSMutableData()
        guard let file = CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(file, self, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(file) ? data as Data : nil
    }
}
