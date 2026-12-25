#if APP_SANDBOX
import AVFoundation
import CoreTransferable
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// The share menu. iOS's own lists real people and apps, so one stray tap could
// send something. This one makes the file, as iOS would, shows it and says what
// it is: «ejemplo1-perder.png · 1080 × 1350 · claro · 320 KB». The robot reads it
// at `sandbox.share.title`. It has the name of SwiftUI's `ShareLink`.

/// One file, once it's made.
struct SandboxFile {
    var text: String
    var picture: UIImage?
}

// MARK: - What it shows

@MainActor
final class SandboxShareController: UIViewController {
    private let describe: () async -> [SandboxFile]

    init(_ describe: @escaping () async -> [SandboxFile]) {
        self.describe = describe
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGray4
        let label = UILabel()
        label.numberOfLines = 0
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 13)
        label.text = "…"
        let pictures = UIStackView()
        pictures.spacing = 8
        pictures.distribution = .fillEqually
        let close = UIButton(type: .system, primaryAction: UIAction(title: "Cerrar") { [weak self] _ in self?.dismiss(animated: true) })
        close.accessibilityIdentifier = "sandbox.share.close"
        let stack = UIStackView(arrangedSubviews: [pictures, label, close])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8), stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24), stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8),
        ])
        label.setContentCompressionResistancePriority(.required, for: .vertical)
        Task {
            let files = await describe()
            for picture in files.compactMap(\.picture) {
                let image = UIImageView(image: picture)
                image.contentMode = .scaleAspectFit
                image.setContentCompressionResistancePriority(.init(1), for: .vertical)
                image.setContentCompressionResistancePriority(.init(1), for: .horizontal)
                image.setContentHuggingPriority(.init(1), for: .vertical)
                pictures.addArrangedSubview(image)
            }
            label.text = files.map(\.text).joined(separator: "\n")
            // Only once it's ready, so the robot never reads the «…».
            label.accessibilityIdentifier = "sandbox.share.title"
        }
    }
}

@MainActor
enum SandboxShare {
    /// Makes the file the way iOS would when someone picks where to send it.
    static func describe(_ item: some Transferable) async -> SandboxFile {
        let provider = NSItemProvider()
        provider.register(item)
        guard let type = provider.registeredTypeIdentifiers.first else { return SandboxFile(text: "\(Swift.type(of: item)): nothing to share") }
        let made: Result<URL, any Error> = await withCheckedContinuation { answer in
            _ = provider.loadFileRepresentation(forTypeIdentifier: type) { file, error in
                answer.resume(returning: Result {
                    guard let file else { throw error ?? CocoaError(.fileNoSuchFile) }
                    // iOS deletes it as soon as this block ends.
                    let folder = URL.cachesDirectory.appending(path: "sandbox-share/\(UUID().uuidString)")
                    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                    let copy = folder.appending(path: file.lastPathComponent)
                    try FileManager.default.copyItem(at: file, to: copy)
                    return copy
                })
            }
        }
        switch made {
        case .failure(let error): return SandboxFile(text: "\(type): \(error.localizedDescription)")
        case .success(let file): return await describe(file: file)
        }
    }

    static func describe(file: URL) async -> SandboxFile {
        var parts = [file.lastPathComponent], picture: UIImage?
        switch UTType(filenameExtension: file.pathExtension) {
        case .png?:
            picture = UIImage(contentsOfFile: file.path)
            if let picture { parts += ["\(Int(picture.size.width)) × \(Int(picture.size.height))", isDark(picture) ? "oscuro" : "claro"] }
        case .pdf?:
            if let paper = CGPDFDocument(file as CFURL), let page = paper.page(at: 1) {
                let size = page.getBoxRect(.mediaBox).size
                parts += ["\(paper.numberOfPages) pages", "\(Int(size.width.rounded())) × \(Int(size.height.rounded())) pt"]
                picture = UIGraphicsImageRenderer(size: size).image { context in
                    UIColor.white.setFill()
                    context.fill(CGRect(origin: .zero, size: size))
                    context.cgContext.translateBy(x: 0, y: size.height)
                    context.cgContext.scaleBy(x: 1, y: -1)
                    context.cgContext.drawPDFPage(page)
                }
            }
        case .mpeg4Movie?:
            let film = AVURLAsset(url: file)
            do {
                let length = try await film.load(.duration)
                let frames = AVAssetImageGenerator(asset: film)
                (frames.requestedTimeToleranceBefore, frames.requestedTimeToleranceAfter) = (CMTime(value: 1, timescale: 10), .zero)
                let last = try await frames.image(at: length - CMTime(value: 1, timescale: 10)).image
                parts += [String(format: "%.1f s", length.seconds), "\(last.width) × \(last.height)"]
                picture = UIImage(cgImage: last)
            } catch {
                parts.append("the video can't be read: \(error.localizedDescription)")
            }
        default: parts.append("a kind of file that isn't expected")
        }
        if let size = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize { parts.append("\(size / 1000) KB") }
        return SandboxFile(text: parts.joined(separator: " · "), picture: picture)
    }

    /// By its corner: the page and the background have the same color.
    private static func isDark(_ picture: UIImage) -> Bool {
        guard let corner = picture.cgImage?.cropping(to: CGRect(x: 4, y: 4, width: 1, height: 1)) else { return false }
        var bytes = [UInt8](repeating: 0, count: 4)
        let context = CGContext(data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(corner, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return bytes[0] < 128
    }
}

// MARK: - SwiftUI's

/// Looks like the real one: a button with the same label.
struct ShareLink<Label: View>: View {
    private let describe: () async -> [SandboxFile]
    private let label: Label
    @State private var isOpen = false

    var body: some View {
        Button { isOpen = true } label: { label }
            .sheet(isPresented: $isOpen) { Menu(describe: describe).ignoresSafeArea() }
    }

    private struct Menu: UIViewControllerRepresentable {
        let describe: () async -> [SandboxFile]
        func makeUIViewController(context: Context) -> SandboxShareController { SandboxShareController(describe) }
        func updateUIViewController(_ controller: SandboxShareController, context: Context) {}
    }

    init<Item: Transferable, I: Transferable, C: Transferable>(item: Item, preview: SharePreview<I, C>, @ViewBuilder label: () -> Label) {
        describe = { [await SandboxShare.describe(item)] }
        self.label = label()
    }

    init<Items: RandomAccessCollection, I: Transferable, C: Transferable>(
        items: Items, preview: @escaping (Items.Element) -> SharePreview<I, C>, @ViewBuilder label: () -> Label
    ) where Items.Element: Transferable {
        describe = {
            var all: [SandboxFile] = []
            for item in items { all.append(await SandboxShare.describe(item)) }
            return all
        }
        self.label = label()
    }
}
#endif
