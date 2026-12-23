import SwiftUI
import UniformTypeIdentifiers

/// Light or dark, and where it goes. The iPhone's own share menu does the rest.
struct ShareView: View {
    @Bindable var post: Post
    let dark: Bool

    @SavedLook private var look

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            LightOrDark(dark: dark) { post.dark = $0 }
            ForEach(PageFormat.allCases) { format in
                let file = image(format)
                if format == .print {
                    ShareLink(item: SharedSheets(canvases: [file.canvas], name: file.name), preview: SharePreview(file.name)) { row(format) }
                } else {
                    ShareLink(item: file, preview: SharePreview(file.name)) { row(format) }
                }
            }
            if let original = post.original {
                let video = SharedVideo(screenshot: original, clean: image(.story))
                ShareLink(item: video, preview: SharePreview(post.fileName)) {
                    FormatRow(ratio: PageFormat.story.ratio, title: "Video, from the screenshot to the image", detail: nil, symbol: "play.fill")
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 28)
        .padding(.top, 24)
        .presentationDetents([.height(post.original == nil ? 320 : 374)])
    }

    private func image(_ format: PageFormat) -> SharedImage {
        SharedImage(canvas: PostCanvas(content: post.content, style: post.style, format: format, dark: dark, look: look), name: post.fileName)
    }

    private func row(_ format: PageFormat) -> some View {
        FormatRow(ratio: format.ratio, title: format.title, detail: format == .print ? "A4" : "\(Int(format.size.width)) × \(Int(format.size.height))")
    }
}

struct LightOrDark: View {
    let dark: Bool
    let choose: (Bool) -> Void

    var body: some View {
        HStack(spacing: 20) {
            option("Light", false)
            option("Dark", true)
        }
    }

    private func option(_ title: LocalizedStringKey, _ value: Bool) -> some View {
        Button { choose(value) } label: {
            Text(title)
                .fontWeight(dark == value ? .semibold : .regular)
                .foregroundStyle(dark == value ? .primary : .secondary)
                .frame(minHeight: 48)
                .contentShape(.rect)
        }
        .accessibilityAddTraits(dark == value ? .isSelected : [])
    }
}

/// The shape of the file, its name and its size.
struct FormatRow: View {
    let ratio: CGFloat
    let title: LocalizedStringKey
    let detail: String?
    var symbol: String?

    var body: some View {
        HStack(spacing: 16) {
            Rectangle().frame(width: 28 / ratio, height: 28)
                .overlay { if let symbol { Image(systemName: symbol).font(.system(size: 8)).foregroundStyle(.background) } }
                .frame(width: 32)
            Text(title)
            Spacer()
            if let detail { Text(verbatim: detail).font(.subheadline).foregroundStyle(.secondary) }
        }
        .frame(minHeight: 54)
        .contentShape(.rect)
    }
}

extension Post {
    /// "ejemplo-perder-el-tren", so the file can be found later.
    var fileName: String {
        let words = text.lowercased().split { !$0.isLetter && !$0.isNumber }.prefix(4)
        let parts = ([handle] + words.map(String.init)).filter { !$0.isEmpty }
        return parts.isEmpty ? "post" : parts.joined(separator: "-")
    }
}

private extension PageFormat {
    var title: LocalizedStringKey {
        switch self {
        case .portrait: "Portrait"
        case .square: "Square"
        case .story: "Story"
        case .print: "For printing"
        }
    }
}

/// Files are made only once the person has picked where to send them.
private func newFile(_ name: String, _ fileExtension: String) throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder.appending(path: "\(name).\(fileExtension)")
}

struct SharedImage: Transferable {
    let canvas: PostCanvas
    let name: String

    @MainActor private func write() throws -> SentTransferredFile {
        let url = try newFile(name, "png")
        try Exporter.export(canvas, to: url)
        return SentTransferredFile(url)
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .png) { try await $0.write() }
    }
}

struct SharedSheets: Transferable {
    let canvases: [PostCanvas]
    let name: String

    @MainActor private func write() throws -> SentTransferredFile {
        let url = try newFile(name, "pdf")
        try Exporter.sheets(canvases, to: url)
        return SentTransferredFile(url)
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .pdf) { try await $0.write() }
    }
}

struct SharedVideo: Transferable {
    let screenshot: Data
    let clean: SharedImage

    @MainActor private func write() async throws -> SentTransferredFile {
        guard let picture = CGImage.decode(screenshot) else { throw Capture.Problem.cantOpen }
        let reading = try await ScreenshotReader.readInBackground(picture)
        let url = try newFile(clean.name, "mp4")
        try await CleaningVideo(screenshot: picture, reading: reading, clean: Exporter.image(clean.canvas)).write(to: url)
        return SentTransferredFile(url)
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .mpeg4Movie) { try await $0.write() }
    }
}
