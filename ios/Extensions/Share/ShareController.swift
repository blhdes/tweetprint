import SwiftUI
import UniformTypeIdentifiers

/// The app inside the share menu.
@objc(ShareController) final class ShareController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let provider = (extensionContext?.inputItems as? [NSExtensionItem])?
            .flatMap { $0.attachments ?? [] }
            .first { $0.hasItemConformingToTypeIdentifier(UTType.image.identifier) }
        let screen = UIHostingController(rootView: SharedScreenshot(provider: provider) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        })
        addChild(screen)
        screen.view.frame = view.bounds
        screen.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(screen.view)
        screen.didMove(toParent: self)
    }
}

/// The screenshot turns into the clean image, which is already saved: there is
/// nothing to decide. It can be copied to paste it somewhere right away.
struct SharedScreenshot: View {
    let provider: NSItemProvider?
    let done: () -> Void

    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look
    @State private var unread = Unread()
    @State private var capture: Capture?
    @State private var clean = false
    @State private var copied = false
    @State private var problem: LocalizedStringResource?

    var body: some View {
        ZStack {
            (scheme == .dark ? Color.black : .white).ignoresSafeArea()
            if let capture {
                CleaningView(capture: capture) { withAnimation { clean = true } }
            } else if let problem {
                Text(problem).font(.title3.weight(.medium)).multilineTextAlignment(.center).padding(.horizontal, 40)
            } else {
                UnreadView(unread: unread).overlay(alignment: .bottom) {
                    GettingReady(onGlass: true).multilineTextAlignment(.center).dynamicTypeSize(...DynamicTypeSize.overImage).padding(.horizontal, 20).padding(.bottom, 8)
                }
            }
        }
        .overlay(alignment: .bottomLeading) {
            if clean, let capture {
                Button { copy(capture) } label: { label(copied ? "Copied" : "Copy") }.padding(.leading, 24)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if clean || problem != nil {
                Button(action: done) { label("Done") }.padding(.trailing, 24)
            }
        }
        .buttonStyle(.plain)
        .task { await receive() }
    }

    private func label(_ text: LocalizedStringKey) -> some View {
        Text(text).fontWeight(.semibold).dynamicTypeSize(...DynamicTypeSize.overImage).frame(minHeight: 44).contentShape(.rect)
    }

    private func receive() async {
        guard let provider, let data = await provider.imageData() else {
            problem = Capture.Problem.cantOpen.message
            return
        }
        do {
            let place = try Inbox.add(data)
            do {
                guard let image = CGImage.decode(data) else { throw Capture.Problem.cantOpen }
                unread.picture = await Unread.Picture(image)
                let capture = try await Capture.read(image)
                try Inbox.finish(place, as: Inbox.Item(capture))
                self.capture = capture
            } catch Capture.Problem.noAnswer {
                // It stays in the inbox, and the app reads it.
                problem = "This is taking too long. Open Postprint and it will finish there."
            } catch let error as Capture.Problem {
                Inbox.remove(place)
                problem = error.message
            }
        } catch {
            print("SharedScreenshot: saving what was shared failed: \(error)")
            problem = "It couldn't be saved. Add it from the app with +."
        }
    }

    private func copy(_ capture: Capture) {
        let canvas = PostCanvas(content: PostContent(capture.reading), style: .classic, dark: scheme == .dark, look: look)
        do {
            guard let image = try Exporter.image(canvas).encoded(as: .png) else { throw Exporter.Failed() }
            UIPasteboard.general.setData(image, forPasteboardType: UTType.png.identifier)
            copied = true
        } catch {
            print("SharedScreenshot: copying the image failed: \(error)")
        }
    }
}

private extension NSItemProvider {
    /// Photos hands over a file; the screenshot editor, sometimes only a picture.
    func imageData() async -> Data? {
        if let type = registeredTypeIdentifiers.first(where: { UTType($0)?.conforms(to: .image) ?? false }) {
            let data: Data? = await withCheckedContinuation { answer in
                _ = loadDataRepresentation(forTypeIdentifier: type) { data, error in
                    if let error { print("ShareController: loading \(type) failed: \(error)") }
                    answer.resume(returning: data)
                }
            }
            if let data { return data }
        }
        guard canLoadObject(ofClass: UIImage.self) else { return nil }
        return await withCheckedContinuation { answer in
            _ = loadObject(ofClass: UIImage.self) { image, error in
                if let error { print("ShareController: loading the picture failed: \(error)") }
                answer.resume(returning: (image as? UIImage)?.pngData())
            }
        }
    }
}
