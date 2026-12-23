import PhotosUI
import SwiftData
import SwiftUI

/// The first screen: every saved image, together.
struct WallView: View {
    // From the design workshop: wall=6 cornerRadius=9 columns=2 spacing=11
    private static let tone = 0.06, cornerRadius: CGFloat = 9, columns = 2, spacing: CGFloat = 11, side: CGFloat = 16

    @Environment(\.modelContext) private var store
    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look
    @Query(sort: \Post.createdAt, order: .reverse) private var posts: [Post]
    @Namespace private var zoom
    @State private var path: [Post] = []
    @State private var picked: PhotosPickerItem?
    @State private var capture: Capture?
    @State private var problem: LocalizedStringKey?
    @State private var choosing = false

    var body: some View {
        NavigationStack(path: $path) {
            wall
                .background(Color(white: scheme == .dark ? Self.tone : 1 - Self.tone))
                .overlay(alignment: .bottomTrailing) { addButton }
                .overlay(alignment: .bottomLeading) { settingsButton }
                .sheet(isPresented: $choosing) { SettingsView() }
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
        GeometryReader { screen in
            let width = (screen.size.width - 2 * Self.side - Self.spacing * CGFloat(Self.columns - 1)) / CGFloat(Self.columns)
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: Self.spacing), count: Self.columns), spacing: Self.spacing) {
                    ForEach(posts) { post in tile(post, width) }
                }
                .padding(.top, 12)
                .padding(.bottom, 96)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .overlay { if posts.isEmpty { empty } }
        }
    }

    private func tile(_ post: Post, _ width: CGFloat) -> some View {
        Button { path = [post] } label: {
            PostImage(canvas: PostCanvas(content: post.content, style: post.style, dark: post.dark ?? (scheme == .dark), look: look), width: width)
                .clipShape(.rect(cornerRadius: Self.cornerRadius / CGFloat(Self.columns), style: .continuous))
        }
        .buttonStyle(.plain)
        .matchedTransitionSource(id: post.id, in: zoom)
        .contextMenu {
            Button("Delete", systemImage: "trash", role: .destructive) { withAnimation { store.delete(post) } }
        }
    }

    private var empty: some View {
        Text("Take a screenshot of a post and add it here.")
            .font(.title3.weight(.medium))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 56)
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
