import PhotosUI
import SwiftData
import SwiftUI

/// Every saved image, together. The app opens on the newest one, full screen,
/// and the wall is one step back.
struct WallView: View {
    @Environment(\.modelContext) private var store
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var phase
    @SavedLook private var look
    @Query(sort: \Post.createdAt, order: .reverse) private var posts: [Post]
    @Namespace private var zoom
    @State private var path: [Post]
    @State private var picked: PhotosPickerItem?
    @State private var capture: Capture?
    @State private var problem: LocalizedStringResource?
    @State private var query = ""
    @State private var collecting = false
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
                .overlay(alignment: .bottom) { bar }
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
        .onChange(of: phase, initial: true) { _, phase in
            if phase == .active { Task { await collect() } }
        }
        .onChange(of: Errand.shared.cleanLast, initial: true) { _, asked in
            guard asked else { return }
            Errand.shared.cleanLast = false
            Task { await cleanLast() }
        }
        .alert("Couldn't add it", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } }), presenting: problem) { _ in
            Button("OK") {}
        } message: { Text($0) }
    }

    private var wall: some View {
        WallGrid(items: shown) { post, width in tile(post, width) } header: { EmptyView() }
            .scrollDismissesKeyboard(.immediately)
            .overlay {
                if posts.isEmpty {
                    Welcome { rescuing = true }
                } else if shown.isEmpty {
                    Text("Nothing with “\(query)”").font(.title3.weight(.medium)).multilineTextAlignment(.center).padding(.horizontal, 40)
                }
            }
    }

    private var shown: [Post] {
        query.isEmpty ? posts : posts.filter { Search.matches(query, text: $0.text, name: $0.name, handle: $0.handle) }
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

    /// Glass, because the images scroll under it. The search shows up once the
    /// wall no longer fits on the screen.
    private var bar: some View {
        HStack(spacing: 12) {
            settingsButton
            if posts.count > 6 || !query.isEmpty { SearchField(query: $query) } else { Spacer() }
            addButton
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private var addButton: some View {
        PhotosPicker(selection: $picked, matching: .screenshots) {
            Image(systemName: "plus").font(.title3.weight(.medium)).frame(width: 32, height: 32)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel("Add a screenshot")
    }

    private var settingsButton: some View {
        Button { choosing = true } label: {
            Image(systemName: "gearshape").font(.title3.weight(.medium)).frame(width: 32, height: 32)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel("Settings")
    }

    // MARK: Adding

    private func read(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else { throw Capture.Problem.cantOpen }
            capture = try await Capture.read(data)
        } catch {
            fail(error)
        }
    }

    /// Asked from the Action button, Control Center or Siri.
    private func cleanLast() async {
        // Whatever was open closes: the image takes the whole screen.
        (choosing, rescuing) = (false, false)
        go(to: [])
        let access = await Screenshots.askAccess()
        guard access == .authorized || access == .limited else {
            problem = "To clean the last screenshot, give the app access to Photos in the iPhone's Settings."
            return
        }
        guard let last = Screenshots.last() else {
            problem = "There are no screenshots yet."
            return
        }
        if let known = posts.first(where: { $0.screenshot == last.localIdentifier }) {
            path = [known]
            return
        }
        do {
            guard case .image(let image) = await Screenshots.open(last, fromCloud: true) else { throw Capture.Problem.cantOpen }
            capture = try await Capture.read(image, screenshot: last.localIdentifier)
        } catch {
            fail(error)
        }
    }

    /// What came through the share menu. It was already seen clean there, so
    /// it opens without the animation.
    private func collect() async {
        guard !collecting else { return }
        collecting = true
        defer { collecting = false }
        var newest: Post?
        for arrival in Inbox.arrivals() {
            switch arrival {
            case .ready(let item, let place):
                newest = store.keep(Post(item))
                Inbox.remove(place)
            case .unread(let data, let place):
                // Out of the way first: a picture that fails must not come back.
                Inbox.remove(place)
                do {
                    newest = store.keep(Post(try await Capture.read(data).reading))
                } catch {
                    fail(error)
                }
            }
        }
        if let newest { open(newest) }
    }

    private func fail(_ error: any Error) {
        print("WallView: adding a screenshot failed: \(error)")
        problem = (error as? Capture.Problem ?? .cantRead).message
    }

    /// The clean image is already on screen: open its editor underneath.
    private func finish(_ capture: Capture) {
        open(store.keep(Post(capture.reading, screenshot: capture.screenshot)))
        withAnimation(.easeOut(duration: 0.3).delay(0.1)) { self.capture = nil }
    }

    private func open(_ post: Post) {
        query = ""
        go(to: [post])
    }

    private func go(to place: [Post]) {
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { path = place }
    }
}
