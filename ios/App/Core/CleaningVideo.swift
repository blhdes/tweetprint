import AVFoundation
import CoreGraphics

/// The screenshot, everything that isn't the tweet fading away, and then the
/// pictures flying to their place in the clean image while the words change. Vertical, for Reels, TikTok
/// and stories, with no sound: each app adds its own music.
nonisolated struct CleaningVideo: @unchecked Sendable {
    struct Failed: Error { var reason: String }

    static let size = CGSize(width: 1080, height: 1920)
    private static let fps = 30

    let screenshot: CGImage
    let reading: Reading
    /// The clean image, already drawn at `size`.
    let clean: CGImage
    /// What it says: the whole post, or one phrase of it.
    let text: String

    // Seconds. Long enough to recognize the screenshot before it changes.
    private let wipe = 0.9...1.5, move = 1.7...2.7
    /// The clean image stays as long as it takes to read it.
    private var length: Double {
        let words = text.split(whereSeparator: \.isWhitespace).count
        return move.upperBound + min(max(Double(words) / 3, 2.5), 8)
    }

    @concurrent func write(to url: URL) async throws {
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: Int(Self.size.width), AVVideoHeightKey: Int(Self.size.height),
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 10_000_000],
            AVVideoColorPropertiesKey: [
                AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
        ])
        let frames = writer.inputPixelBufferReceiver(for: input, pixelBufferAttributes: CVPixelBufferCreationAttributes(
            pixelFormatType: CVPixelFormatType(rawValue: kCVPixelFormatType_32BGRA), size: CVImageSize(Self.size)))
        try writer.start()
        writer.startSession(atSourceTime: .zero)

        let flights = flights()
        var last: (picture: CVReadOnlyPixelBuffer, stage: Int?)?
        for frame in 0..<Int(length * Double(Self.fps)) {
            try Task.checkCancellation()
            let time = Double(frame) / Double(Self.fps), stage = stage(at: time)
            // Most of the time nothing moves: the same picture is used again.
            if last == nil || stage == nil || last?.stage != stage {
                guard let pool = frames.pixelBufferPool else { throw Failed(reason: "no pixel buffers") }
                let picture = try pool.makeMutablePixelBuffer()
                try picture.withUnsafeBuffer { try draw(at: time, flights, on: $0) }
                last = (CVReadOnlyPixelBuffer(picture), stage)
            }
            if let last { try await frames.append(last.picture, with: CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(Self.fps))) }
        }
        frames.finish()
        await writer.finishWriting()
        guard writer.status == .completed else { throw Failed(reason: "\(String(describing: writer.error))") }
    }

    /// Nil while something moves.
    private func stage(at time: Double) -> Int? {
        if time <= wipe.lowerBound { return 0 }
        if time >= wipe.upperBound, time <= move.lowerBound { return 1 }
        return time >= move.upperBound ? 2 : nil
    }

    // MARK: One frame

    /// A picture going from its place in the screenshot to the clean image.
    private struct Flight {
        let picture: CGImage
        let from: CGRect, to: CGRect
        /// Of the corners at the end, as a part of the width; 0.5 is a circle.
        let radius: CGFloat
    }

    /// Where the pictures end is measured on the clean image itself.
    private func flights() -> [Flight] {
        guard let map = PixelMap(clean) else { return [] }
        let w = Self.size.width
        var out: [Flight] = []
        if let box = reading.avatarBox, let picture = screenshot.cropping(to: box) {
            // In Classic it is always the first thing from the top, at this
            // distance from the edge (PostStyle.margin) and this wide.
            let side = w * 0.09, x = w * 0.1
            if let top = (0..<map.height).first(where: { map.isInk(Int(x + side / 2), $0) }), isPicture(map, CGRect(x: x, y: CGFloat(top), width: side, height: side)) {
                out.append(Flight(picture: picture, from: place(box), to: CGRect(x: x, y: CGFloat(top), width: side, height: side), radius: 0.5))
            }
        }
        if let box = reading.photoBox, let picture = screenshot.cropping(to: box),
           let end = PostParser(image: clean, map: map, lines: [], read: { _ in [] }).findPhoto(below: 0) {
            out.append(Flight(picture: picture, from: place(box), to: end, radius: 0.02))
        }
        return out
    }

    /// Only Classic has the profile picture: in the others there are words there.
    private func isPicture(_ map: PixelMap, _ box: CGRect) -> Bool {
        let middle = Int(box.minX + box.width * 0.3)..<Int(box.minX + box.width * 0.7)
        return stride(from: box.minY + box.height * 0.2, to: box.maxY - box.height * 0.2, by: 4).allSatisfy { map.coverage(row: Int($0), middle) > 0.5 }
    }

    private func draw(at time: Double, _ flights: [Flight], on buffer: CVPixelBuffer) throws {
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        let page = CGRect(origin: .zero, size: Self.size)
        guard let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer), width: Int(page.width), height: Int(page.height), bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { throw Failed(reason: "no drawing context") }
        context.interpolationQuality = .high
        // Core Graphics counts from the bottom.
        func flipped(_ box: CGRect) -> CGRect { CGRect(x: box.minX, y: page.height - box.maxY, width: box.width, height: box.height) }

        let wiped = eased(time, wipe), span = move.upperBound - move.lowerBound
        // The pictures land before the clean image, with its own, comes up.
        let moved = eased(time, move.lowerBound...move.lowerBound + span * 0.62)
        // The old words are gone before the new ones come: never both at once.
        let leaving = eased(time, move.lowerBound...move.lowerBound + span * 0.4)
        let coming = eased(time, move.upperBound - span * 0.38...move.upperBound)

        context.setFillColor(reading.background)
        context.fill(page)
        let whole = CGRect(x: 0, y: 0, width: screenshot.width, height: screenshot.height)
        if wiped < 1 {
            context.draw(screenshot, in: flipped(place(whole)))
            context.setAlpha(wiped)
            context.fill(page)
        }
        if wiped > 0, coming < 1 {
            context.setAlpha(1 - leaving)
            let flying = flights.map(\.from)
            for box in reading.kept where !flying.contains(where: { $0.intersects(place(box)) }) {
                let hole = box.insetBy(dx: -6, dy: -6).intersection(whole).integral
                if let piece = screenshot.cropping(to: hole) { context.draw(piece, in: flipped(place(hole))) }
            }
        }
        context.setAlpha(coming)
        context.draw(clean, in: page)
        guard wiped > 0, coming < 1 else { return }
        context.setAlpha(1)
        for flight in flights {
            func between(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * moved }
            let box = CGRect(
                x: between(flight.from.minX, flight.to.minX), y: between(flight.from.minY, flight.to.minY),
                width: between(flight.from.width, flight.to.width), height: between(flight.from.height, flight.to.height))
            context.saveGState()
            context.addPath(CGPath(roundedRect: flipped(box), cornerWidth: box.width * flight.radius, cornerHeight: min(box.width * flight.radius, box.height / 2), transform: nil))
            context.clip()
            context.draw(flight.picture, in: flipped(box))
            context.restoreGState()
        }
    }

    /// From the screenshot's pixels to the page: as wide as it, and moved up or
    /// down so the tweet is always in view.
    private func place(_ box: CGRect) -> CGRect {
        guard !box.isNull else { return .null }
        let scale = Self.size.width / CGFloat(screenshot.width), height = CGFloat(screenshot.height) * scale
        let kept = reading.kept.reduce(CGRect.null) { $0.union($1) }
        let extra = Self.size.height - height
        let top = extra >= 0 ? extra / 2 : min(max(Self.size.height / 2 - kept.midY * scale, extra), 0)
        return CGRect(x: box.minX * scale, y: box.minY * scale + top, width: box.width * scale, height: box.height * scale)
    }

    /// 0 before, 1 after, and a soft start and end.
    private func eased(_ time: Double, _ range: ClosedRange<Double>) -> Double {
        let t = min(max((time - range.lowerBound) / (range.upperBound - range.lowerBound), 0), 1)
        return t * t * (3 - 2 * t)
    }
}
