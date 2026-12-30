import CoreGraphics
import Foundation

/// The files that are shared: made when the person picks one, just before the menu opens.
enum SharedFiles {
    private static let folder = FileManager.default.temporaryDirectory.appending(path: "shared")

    static func new(_ name: String, _ fileExtension: String) throws -> URL {
        let place = folder.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
        return place.appending(path: "\(name).\(fileExtension)")
    }

    /// Whoever got them has their own copy. Called when the app opens and when
    /// a post is deleted, so nothing of it stays behind.
    static func clear() {
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        do {
            try FileManager.default.removeItem(at: folder)
        } catch {
            print("SharedFiles: the files made to share can't be removed: \(error)")
        }
    }
}

/// Something that can be shared, once it's a file.
protocol Shareable {
    func write() async throws -> URL
}

struct SharedImage: Shareable {
    let canvas: PostCanvas
    let name: String

    func write() throws -> URL {
        let url = try SharedFiles.new(name, "png")
        try Exporter.export(canvas, to: url)
        return url
    }
}

struct SharedSheets: Shareable {
    let canvases: [PostCanvas]
    let name: String

    func write() throws -> URL {
        let url = try SharedFiles.new(name, "pdf")
        try Exporter.sheets(canvases, to: url)
        return url
    }
}

struct SharedStrips: Shareable {
    let strips: [StripCanvas]
    let cut: CutMark
    let name: String

    func write() throws -> URL {
        let url = try SharedFiles.new(name, "pdf")
        try Exporter.strips(strips, cut: cut, to: url)
        return url
    }
}

struct SharedVideo: Shareable {
    let screenshot: Data
    let clean: SharedImage

    func write() async throws -> URL {
        guard let picture = CGImage.decode(screenshot) else { throw Capture.Problem.cantOpen }
        let reading = try await ScreenshotReader.readInBackground(picture)
        let url = try SharedFiles.new(clean.name, "mp4")
        try await CleaningVideo(screenshot: picture, reading: reading, clean: Exporter.image(clean.canvas), text: clean.canvas.content.text).write(to: url)
        return url
    }
}
