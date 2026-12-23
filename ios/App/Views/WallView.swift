import PhotosUI
import SwiftData
import SwiftUI

/// Every saved image, together. The app opens on the newest one, full screen,
/// and the wall is one step back.
struct WallView: View {
    @Environment(\.modelContext) private var store
    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look
    @Query(sort: \Post.createdAt, order: .reverse) private var posts: [Post]
    @Namespace private var zoom
    @State private var path: [Post]
    @State private var picked: PhotosPickerItem?
    @State private var capture: Capture?
    @State private var problem: LocalizedStringKey?
    @State private var choosing = false
    @State private var rescuing = false
    /// Waits for Settings to close: two screens can't open at once.
    @State private var rescueNext = false

    init(opening newest: Post?) {
        _path = State(initialValue: newest.map { [$0] } ?? [])
    }

    var body: some View {
        NavigationStack(path: $path) {
            wall
                .background(Color.wall(dark: scheme == .dark))
                .overlay(alignment: .bottomTrailing) { addButton }
                .overlay(alignment: .bottomLeading) { settingsButton }
                .sheet(isPresented: $choosing) {
                    rescuing = rescueNext
                    rescueNext = false
                } content: {
                    SettingsView {
                        rescueNext = true
                        choosing = false
                    }
                }
                .fullScreenCover(isPresented: $rescuing) { RescueView() }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Post.self) { post in
                    EditorView(post: post).navigationTransition(.zoom(sourceID: post.id, in: zoom))
                }
        }
        .overlay {
            if let capture {
                CleaningView(capture: capture) { finish(capture) }
            }
        }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            picked = nil
            Task { await read(item) }
        }
        .alert("Couldn't add it", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } }), presenting: problem) { _ in
            Button("OK") {}
        } message: { Text($0) }
    }

    private var wall: some View {
        WallGrid(items: posts) { post, width in tile(post, width) } header: { EmptyView() }
            .overlay { if posts.isEmpty { Welcome { rescuing = true } } }
    }

    private func tile(_ post: Post, _ width: CGFloat) -> some View {
        Button { path = [post] } label: {
            PostImage(canvas: PostCanvas(content: post.content, style: post.style, dark: post.dark ?? (scheme == .dark), look: look), width: width)
        }
        .buttonStyle(.plain)
        .matchedTransitionSource(id: post.id, in: zoom)
        .contextMenu {
            Button("Delete", systemImage: "trash", role: .destructive) { withAnimation { store.delete(post) } }
        }
    }

    /// Glass, because the images scroll under it.
    private var addButton: some View {
        PhotosPicker(selection: $picked, matching: .screenshots) {
            Image(systemName: "plus").font(.title3.weight(.medium)).frame(width: 32, height: 32)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel("Add a screenshot")
        .padding(.trailing, 20)
        .padding(.bottom, 8)
    }

    private var settingsButton: some View {
        Button { choosing = true } label: {
            Image(systemName: "gearshape").font(.title3.weight(.medium)).frame(width: 32, height: 32)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel("Settings")
        .padding(.leading, 20)
        .padding(.bottom, 8)
    }

    // MARK: Adding

    private func read(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self), let image = CGImage.decode(data) else {
                problem = "This picture can't be opened."
                return
            }
            let reading = try await ScreenshotReader.readInBackground(image)
            guard !reading.text.isEmpty || reading.photo != nil else {
                problem = "There is no text in this picture."
                return
            }
            capture = Capture(image: image, reading: reading)
        } catch {
            print("WallView: reading the screenshot failed: \(error)")
            problem = "This picture can't be read. Try another one."
        }
    }

    /// The clean image is already on screen: open its editor underneath.
    private func finish(_ capture: Capture) {
        let post = Post(capture.reading)
        store.insert(post)
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { path = [post] }
        withAnimation(.easeOut(duration: 0.3).delay(0.1)) { self.capture = nil }
    }
}
