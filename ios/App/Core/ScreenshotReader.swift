import CoreGraphics
import Foundation
import Vision

/// What was found in a screenshot of a post. Rectangles are in pixels.
nonisolated struct Reading: @unchecked Sendable {
    var text = ""
    var name = ""
    /// Without the "@".
    var handle = ""
    var avatar: CGImage?
    var photo: CGImage?
    /// The parts of the screenshot that stay; the rest fades away.
    var kept: [CGRect] = []
    var background = CGColor(red: 1, green: 1, blue: 1, alpha: 1)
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
    }

    static func read(_ image: CGImage, cpuOnly: Bool = false) throws -> Reading {
        let lines = try recognize(image, cpuOnly: cpuOnly)
        guard let map = PixelMap(image) else { return Reading(text: lines.map(\.text).joined(separator: "\n")) }
        return PostParser(image: image, map: map, lines: lines).parse()
    }

    /// Reading takes a moment, so it happens away from the screen's thread.
    @concurrent static func readInBackground(_ image: CGImage) async throws -> Reading { try read(image) }

    private static func recognize(_ image: CGImage, cpuOnly: Bool) throws -> [Line] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        if cpuOnly, let cpu = try request.supportedComputeStageDevices[.main]?.first(where: { if case .cpu = $0 { true } else { false } }) {
            request.setComputeDevice(cpu, for: .main)
        }
        try VNImageRequestHandler(cgImage: image).perform([request])
        let (w, h) = (CGFloat(image.width), CGFloat(image.height))
        return (request.results ?? []).compactMap { found in
            guard let best = found.topCandidates(1).first else { return nil }
            // Vision counts from 0 to 1, from the bottom left corner.
            func pixels(_ b: CGRect) -> CGRect { CGRect(x: b.minX * w, y: (1 - b.maxY) * h, width: b.width * w, height: b.height * h) }
            let text = best.string
            let last = text.lastIndex(of: " ").flatMap { try? best.boundingBox(for: text.index(after: $0)..<text.endIndex) }
            return Line(text: text, box: pixels(found.boundingBox), lastWord: last.map { pixels($0.boundingBox) })
        }
        .sorted { $0.box.minY < $1.box.minY }
    }
}
