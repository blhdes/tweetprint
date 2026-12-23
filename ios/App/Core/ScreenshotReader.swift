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
    /// Which of those are pictures.
    var avatarBox: CGRect?
    var photoBox: CGRect?
    var background = CGColor(red: 1, green: 1, blue: 1, alpha: 1)
    /// It has everything a post has. Pictures the person picks are read anyway.
    var isPost = false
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
        /// Where the "@handle" sits, if there is one.
        var handle: CGRect?

        func moved(down y: CGFloat) -> Line {
            Line(text: text, box: box.offsetBy(dx: 0, dy: y), lastWord: lastWord?.offsetBy(dx: 0, dy: y), handle: handle?.offsetBy(dx: 0, dy: y))
        }
    }

    static func read(_ image: CGImage, cpuOnly: Bool = false) throws -> Reading {
        guard let map = PixelMap(image) else { return Reading(text: try recognize(image, cpuOnly: cpuOnly).map(\.text).joined(separator: "\n")) }
        // Vision skips whole lines in a tall image, so it reads it in strips.
        let lines = try map.strips().flatMap { rows -> [Line] in
            let strip = CGRect(x: 0, y: rows.lowerBound, width: image.width, height: rows.count)
            guard let piece = image.cropping(to: strip) else { return [] }
            return try recognize(piece, cpuOnly: cpuOnly).map { $0.moved(down: strip.minY) }
        }
        return try PostParser(image: image, map: map, lines: lines) { try recognize($0, cpuOnly: cpuOnly, corrected: false) }.parse()
    }

    /// A quick look, about ten times faster than reading: every post has an "@".
    static func mayHoldPost(_ image: CGImage) throws -> Bool {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .fast
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).contains { $0.topCandidates(1).first?.string.contains(PostParser.handle) ?? false }
    }

    /// Reading takes a moment, so it happens away from the screen's thread.
    @concurrent static func readInBackground(_ image: CGImage) async throws -> Reading { try read(image) }

    /// Names are read as they are: correcting them turns "IA" into "lA".
    private static func recognize(_ image: CGImage, cpuOnly: Bool, corrected: Bool = true) throws -> [Line] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = corrected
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
            func place(_ range: Range<String.Index>) -> CGRect? { (try? best.boundingBox(for: range)).map { pixels($0.boundingBox) } }
            return Line(
                // "IA" is often read as "lA": no word starts like that.
                text: text.replacing(#/(^|[\s("«¿¡])l(?=[A-ZÁÉÍÓÚÑ])/#) { "\($0.1)I" },
                box: pixels(found.boundingBox),
                lastWord: text.lastIndex(of: " ").flatMap { place(text.index(after: $0)..<text.endIndex) },
                handle: text.firstMatch(of: PostParser.handle).flatMap { place($0.range) })
        }
        .sorted { $0.box.minY < $1.box.minY }
    }
}
