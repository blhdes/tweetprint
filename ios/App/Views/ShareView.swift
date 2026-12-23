import SwiftUI
import UniformTypeIdentifiers

/// Light or dark, and where it goes. The iPhone's own share menu does the rest.
struct ShareView: View {
    @Bindable var post: Post
    let dark: Bool

    @SavedLook private var look

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 20) {
                look("Light", false)
                look("Dark", true)
            }
            ForEach(PageFormat.allCases) { format in
                let file = SharedImage(canvas: PostCanvas(content: post.content, style: post.style, format: format, dark: dark, look: look), name: fileName)
                if format == .print {
                    ShareLink(item: SharedPDF(image: file), preview: SharePreview(fileName)) { row(format) }
                } else {
                    ShareLink(item: file, preview: SharePreview(fileName)) { row(format) }
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 28)
        .padding(.top, 24)
        .presentationDetents([.height(320)])
    }

    private func look(_ title: LocalizedStringKey, _ value: Bool) -> some View {
        Button { post.dark = value } label: {
            Text(title)
                .fontWeight(dark == value ? .semibold : .regular)
                .foregroundStyle(dark == value ? .primary : .secondary)
                .frame(minHeight: 48)
                .contentShape(.rect)
        }
        .accessibilityAddTraits(dark == value ? .isSelected : [])
    }

    private func row(_ format: PageFormat) -> some View {
        HStack(spacing: 16) {
            Rectangle().frame(width: 28 / format.ratio, height: 28).frame(width: 32)
            Text(format.title)
            Spacer()
            Text(verbatim: format == .print ? "A4" : "\(Int(format.size.width)) × \(Int(format.size.height))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(minHeight: 54)
        .contentShape(.rect)
    }

    /// "ejemplo-perder-el-tren", so the file can be found later.
    private var fileName: String {
        let words = post.text.lowercased().split { !$0.isLetter && !$0.isNumber }.prefix(4)
        let parts = ([post.handle] + words.map(String.init)).filter { !$0.isEmpty }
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

/// The file is made only once the person has picked where to send it.
struct SharedImage: Transferable {
    let canvas: PostCanvas
    let name: String

    @MainActor func write(_ fileExtension: String) throws -> SentTransferredFile {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: "\(name).\(fileExtension)")
        try Exporter.export(canvas, to: url)
        return SentTransferredFile(url)
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .png) { try await $0.write("png") }
    }
}

struct SharedPDF: Transferable {
    let image: SharedImage

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .pdf) { try await $0.image.write("pdf") }
    }
}
