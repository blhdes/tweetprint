import CoreGraphics
import Foundation

/// A screenshot and what was read in it.
struct Capture {
    let image: CGImage
    let reading: Reading
    /// Where it is in Photos, when the app took it from there by itself.
    var screenshot: String?

    /// Around 150 KB, light enough to keep with every tweet.
    var original: Data? { Self.original(image) }
    nonisolated static func original(_ image: CGImage) -> Data? { image.encoded(as: .heic, quality: 0.7) }

    enum Problem: Error {
        case cantOpen, noText, cantRead

        var message: LocalizedStringResource {
            switch self {
            case .cantOpen: "This picture can't be opened."
            case .noText: "There is no text in this picture."
            case .cantRead: "This picture can't be read. Try another one."
            }
        }
    }

    static func read(_ data: Data) async throws(Problem) -> Capture {
        guard let image = CGImage.decode(data) else { throw .cantOpen }
        return try await read(image)
    }

    static func read(_ image: CGImage, screenshot: String? = nil) async throws(Problem) -> Capture {
        let reading: Reading
        do {
            reading = try await ScreenshotReader.readInBackground(image)
        } catch {
            print("Capture: reading the screenshot failed: \(error)")
            throw .cantRead
        }
        guard !reading.text.isEmpty || reading.photo != nil else { throw .noText }
        return Capture(image: image, reading: reading, screenshot: screenshot)
    }
}
