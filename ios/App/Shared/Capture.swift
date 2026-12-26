import CoreGraphics
import Foundation

/// A screenshot that's being read. It's on screen meanwhile, dimmed.
struct Unread: Identifiable {
    struct Picture {
        let image: CGImage
        /// Its own, so that it fills the screen as when it's cleaned.
        let background: CGColor

        init(_ image: CGImage) async {
            self.image = image
            background = await Task.detached { PixelMap.background(of: image) }.value ?? Reading().background
        }
    }

    let id = UUID()
    /// Nil until it's here: it can be coming from iCloud.
    var picture: Picture?
    /// Not on screen: the person went back to the wall, or has a post open. It's
    /// still being read.
    var isAside = false
}

/// A screenshot and what was read in it.
struct Capture: Identifiable {
    let id = UUID()
    let image: CGImage
    let reading: Reading
    /// Where it is in Photos, when the app took it from there by itself.
    var screenshot: String?
    /// It wasn't on screen while it was read, so it comes in over something else.
    var isNew = false

    /// Around 150 KB, light enough to keep with every tweet.
    var original: Data? { Self.original(image) }
    nonisolated static func original(_ image: CGImage) -> Data? { image.encoded(as: .heic, quality: 0.7) }

    enum Problem: Error {
        case cantOpen, noText, cantRead, cantSave
        /// Vision is stuck: this picture may be read once the app opens again.
        case noAnswer

        var message: LocalizedStringResource {
            switch self {
            case .cantOpen: "This picture can't be opened."
            case .noText: "There is no text in this picture."
            case .cantRead: "This picture can't be read. Try another one."
            case .cantSave: "Check that the iPhone has space left."
            case .noAnswer: "The iPhone isn't answering. Close the app, open it again and try once more."
            }
        }
    }

    static func read(_ image: CGImage, screenshot: String? = nil) async throws(Problem) -> Capture {
        let reading: Reading
        do {
            reading = try await ScreenshotReader.readInBackground(image)
        } catch is Patience.GaveUp {
            throw .noAnswer
        } catch {
            print("Capture: reading the screenshot failed: \(error)")
            throw .cantRead
        }
        guard !reading.text.isEmpty || reading.photo != nil else { throw .noText }
        return Capture(image: image, reading: reading, screenshot: screenshot)
    }
}
