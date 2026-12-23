import Foundation
import Synchronization
import Vision

/// Now and then Vision never answers: it was seen twice in a Mac that was busy
/// looking through its photo library, and it's stuck inside Apple's code. So
/// every reading has a time limit, and starts again without the Neural Engine,
/// which takes about the same.
nonisolated enum Patience {
    struct GaveUp: Error {}

    /// Seconds. A screenshot takes less than one; the first of all, a few more.
    private static let limit = 8.0, limitsWithoutEngine = [10.0, 15.0]

    /// Once it doesn't answer, the next readings don't wait for it: five minutes.
    private static let gaveUp = Mutex<Date?>(nil)
    private static var engineIsBusy: Bool { gaveUp.withLock { $0.map { $0.timeIntervalSinceNow > -300 } ?? false } }

    static func recognize(_ image: CGImage, cpuOnly: Bool, _ prepare: (VNRecognizeTextRequest) -> Void) throws -> [VNRecognizedTextObservation] {
        func request(cpu: Bool) throws -> VNRecognizeTextRequest {
            let request = VNRecognizeTextRequest()
            prepare(request)
            guard cpu else { return request }
            for (stage, devices) in try request.supportedComputeStageDevices {
                if let device = devices.first(where: { if case .cpu = $0 { true } else { false } }) { request.setComputeDevice(device, for: stage) }
            }
            return request
        }
        if !cpuOnly, !engineIsBusy {
            do {
                return try perform(request(cpu: false), on: image, within: limit)
            } catch is GaveUp {
                print("Patience: Vision didn't answer, reading without the Neural Engine")
                gaveUp.withLock { $0 = .now }
            }
        }
        for seconds in limitsWithoutEngine {
            do {
                return try perform(request(cpu: true), on: image, within: seconds)
            } catch is GaveUp {
                print("Patience: Vision didn't answer in \(seconds) seconds")
            }
        }
        throw GaveUp()
    }

    private static func perform(_ request: VNRecognizeTextRequest, on image: CGImage, within seconds: Double) throws -> [VNRecognizedTextObservation] {
        let work = Work(request: request, image: image)
        // On its own thread, so that one that never ends can be left behind.
        Thread.detachNewThread { work.run() }
        guard work.done.wait(timeout: .now() + seconds) == .success else {
            request.cancel()
            throw GaveUp()
        }
        return try work.result.get()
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
