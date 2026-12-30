import PhotosUI
import SwiftUI

/// Under a photo from Instagram without its words: the person picks the screenshot that has
/// them, when the app couldn't know by itself that it was of the same post.
struct CaptionButton: View {
    private struct Problem {
        let title: LocalizedStringResource
        let message: LocalizedStringResource
    }

    let post: Post

    @State private var picked: PhotosPickerItem?
    @State private var reading = false
    @State private var problem: Problem?

    var body: some View {
        PhotosPicker(selection: $picked, matching: .screenshots) {
            Text("Add the caption").opacity(reading ? 0.4 : 1).frame(minHeight: 44).contentShape(.rect)
        }
        .disabled(reading)
        .onChange(of: picked) { _, item in
            guard let item else { return }
            picked = nil
            Task { await add(item) }
        }
        .alert(Text(problem?.title ?? ""), isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } }), presenting: problem) { _ in
            Button("OK") {}
        } message: { Text($0.message) }
    }

    private func add(_ item: PhotosPickerItem) async {
        reading = true
        defer { reading = false }
        do {
            guard let image = try await item.loadTransferable(type: Data.self).flatMap(CGImage.decode) else { throw Capture.Problem.cantOpen }
            let found = try await Capture.read(image).reading
            guard found.isInstagram, !found.text.isEmpty else {
                return problem = Problem(title: "The whole caption isn't in this picture", message: "In Instagram, tap “more” and take another screenshot.")
            }
            post.complete(with: Post(found))
            post.save()
        } catch {
            print("CaptionButton: adding the caption failed: \(error)")
            problem = Problem(title: "Couldn't add it", message: (error as? Capture.Problem ?? .cantRead).message)
        }
    }
}
