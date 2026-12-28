#if APP_SANDBOX
import AVFoundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// The share menu. iOS's own lists real people and apps, so one stray tap could
// send something. This one gets the same files, shows them and says what
// it is: «ejemplo1-perder.png · 1080 × 1350 · claro · 320 KB». The robot reads it
// at `sandbox.share.title`. It has the name of UIKit's `UIActivityViewController`.

/// One file, once it's made.
struct SandboxFile {
    var text: String
    var picture: UIImage?
}

// MARK: - What it shows

@MainActor
class SandboxShareController: UIViewController {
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

// MARK: - UIKit's

/// It has the name of UIKit's, so the app opens this one.
final class UIActivityViewController: SandboxShareController {
    init(activityItems: [Any], applicationActivities: [Any]?) {
        super.init {
            var all: [SandboxFile] = []
            for case let item as SharedFile in activityItems { all.append(await SandboxShare.describe(file: item.url)) }
            return all.isEmpty ? [SandboxFile(text: "nothing to share")] : all
        }
    }
    required init?(coder: NSCoder) { nil }
}
#endif
