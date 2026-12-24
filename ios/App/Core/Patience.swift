import CoreText
import Foundation
import Synchronization
import Vision

/// Waits for Vision, which can take long for two reasons.
///
/// After installing or updating the app, iOS prepares its text reader for it,
/// in parts: the first time a picture needs one of them. On a Mac each part
/// took from 30 to 60 seconds, and from then on a reading takes less than one.
/// `prepare` asks for all of them as soon as the app opens.
///
/// And once, Vision never answered: it was stuck inside Apple's code. All the
/// readings go through the same queue, so trying again doesn't help. Only
/// opening the app again does.
nonisolated enum Patience {
    struct GaveUp: Error {}

    /// Seconds. A reading can need three parts, and on a busy Mac they took more
    /// than 180. Once one has been given up, the next ones wait little.
    private static let limit = 300, limitWhenStuck = 5

    private struct State {
        /// When each of the readings under way started.
        var started: [ObjectIdentifier: Date] = [:]
        /// Given up, and still without an answer.
        var stuck = 0
        var prepared = false
    }
    private static let state = Mutex(State())

    /// Something is taking so long that the person should know why.
    static var isSlow: Bool { state.withLock { $0.started.values.contains { $0.timeIntervalSinceNow < -4 } } }

    static func recognize(_ image: CGImage, cpuOnly: Bool, _ prepare: (VNRecognizeTextRequest) -> Void) throws -> [VNRecognizedTextObservation] {
        // Vision fails with these, and they can't have words.
        guard image.width > 2, image.height > 2 else { return [] }
        let request = VNRecognizeTextRequest()
        prepare(request)
        if cpuOnly {
            for (stage, devices) in try request.supportedComputeStageDevices {
                if let device = devices.first(where: { if case .cpu = $0 { true } else { false } }) { request.setComputeDevice(device, for: stage) }
            }
        }
        let work = Work(request: request, image: image), id = ObjectIdentifier(work)
        let seconds = state.withLock {
            $0.started[id] = .now
            return $0.stuck > 0 ? limitWhenStuck : limit
        }
        defer { state.withLock { $0.started[id] = nil } }
        // On its own thread, so that one that never ends can be left behind.
        Thread.detachNewThread { work.run() }
        // Second by second: with the app closed, the clock goes on but the
        // reading doesn't, and that time can't count.
        for _ in 0..<seconds where work.done.wait(timeout: .now() + 1) == .success { return try work.result.get() }
        print("Patience: Vision didn't answer in \(seconds) seconds")
        state.withLock { $0.stuck += 1 }
        Thread.detachNewThread {
            work.done.wait()
            state.withLock { $0.stuck -= 1 }
        }
        throw GaveUp()
    }

    /// Has the reader ready before it's needed. The words are in the alphabets
    /// that need a part of their own; the first line is enough for most posts.
    static func prepare() {
        guard state.withLock({ let first = !$0.prepared; $0.prepared = true; return first }) else { return }
        Thread.detachNewThread {
            for words in ["Hello @example", "مرحبا كيف حالك اليوم", "नमस्ते आप कैसे हैं"] {
                guard let picture = drawing(of: words) else { continue }
                do {
                    _ = try recognize(picture, cpuOnly: false) { $0.automaticallyDetectsLanguage = true }
                } catch {
                    return print("Patience: getting the reader ready failed: \(error)")
                }
                // What the person asked for goes first.
                while state.withLock({ !$0.started.isEmpty }) { Thread.sleep(forTimeInterval: 0.5) }
            }
        }
    }

    private static func drawing(of words: String) -> CGImage? {
        guard let context = CGContext(data: nil, width: 800, height: 120, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 800, height: 120))
        context.textPosition = CGPoint(x: 40, y: 45)
        let font = CTFontCreateWithName("Helvetica" as CFString, 44, nil)
        CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: words, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font])), context)
        return context.makeImage()
    }

    /// `result` is written once, before `done`, and read only after it.
    private final class Work: @unchecked Sendable {
        let request: VNRecognizeTextRequest, image: CGImage
        let done = DispatchSemaphore(value: 0)
        var result: Result<[VNRecognizedTextObservation], any Error> = .success([])

        init(request: VNRecognizeTextRequest, image: CGImage) { (self.request, self.image) = (request, image) }

        func run() {
            autoreleasepool {
                result = Result {
                    try VNImageRequestHandler(cgImage: image).perform([request])
                    return request.results ?? []
                }
            }
            done.signal()
        }
    }
}
