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
    @State private var path: [Post] = []
    /// The image that's opening, unless it was tapped on the wall. It covers
    /// everything until its screen is underneath.
    @State private var opening: Post?
    @State private var adding = Adding()
    @State private var picked: PhotosPickerItem?
    @State private var query = ""
    /// The tweets to share together, in the order they were tapped. Nil when
    /// not choosing.
    @State private var chosen: [Post]?
    @State private var sharing = false
    @State private var settings = false
    @State private var rescuing = false
    /// Waits for Settings to close: two screens can't open at once.
    @State private var rescueNext = false

    init(opening newest: Post?) {
        _opening = State(initialValue: newest)
    }

    var body: some View {
        NavigationStack(path: $path) {
            wall
                .background(Color.wall(dark: scheme == .dark))
                .overlay { waiting }
                .overlay(alignment: .bottom) {
                    VStack(spacing: 12) {
                        if isReading { GettingReady(onGlass: true).multilineTextAlignment(.center) }
                        bar.dynamicTypeSize(...DynamicTypeSize.overImage)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
                }
                .sheet(isPresented: $settings) {
                    rescuing = rescueNext
                    rescueNext = false
                } content: {
                    SettingsView {
                        rescueNext = true
                        settings = false
                    }
                }
                .sheet(isPresented: $sharing) { ShareSeveralView(posts: chosen ?? []) }
                .fullScreenCover(isPresented: $rescuing) { RescueView() }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Post.self) { post in
                    EditorView(post: post).navigationTransition(.zoom(sourceID: post.id, in: zoom))
                }
        }
        .overlay {
            if let opening { PostPage(post: opening) }
        }
        .task(id: opening) { await openUnderneath() }
        .overlay {
            if let capture = adding.captures.first {
                CleaningView(capture: capture) { finish(capture) }.id(capture.id)
            }
        }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            picked = nil
            Task { await adding.read(item) }
        }
        .onChange(of: phase, initial: true) { _, phase in
            if phase == .active { Task { if let post = await adding.collect(in: store, onWall: path.isEmpty && opening == nil) { open(post) } } }
            if phase == .background { Shelf.fill(with: posts) }
        }
        .onChange(of: Errand.shared.cleanLast, initial: true) { _, asked in
            guard asked else { return }
            Errand.shared.cleanLast = false
            // Whatever was open closes: the image takes the whole screen.
            (settings, rescuing, sharing, opening) = (false, false, false, nil)
            go(to: [])
            Task { if let post = await adding.cleanLast(saved: posts) { open(post) } }
        }
        // A tap on the widget.
        .onOpenURL { url in
            if let post = posts.first(where: { Shelf.link(to: $0.createdAt) == url }) { open(post) }
        }
        .alert("Couldn't add it", isPresented: Binding(get: { adding.problem != nil }, set: { if !$0 { adding.problem = nil } }), presenting: adding.problem) { _ in
            Button("OK") {}
        } message: { Text($0) }
    }

    // MARK: What's being read

    private var isReading: Bool { !adding.unread.isEmpty }

    /// Under the bar, so that another one can be added meanwhile. A tap goes back to
    /// the wall: the first time after installing the app, reading can take a minute.
    private var waiting: some View {
        ZStack {
            if let unread = adding.waiting {
                UnreadView(unread: unread).onTapGesture { adding.putAside() }.id(unread.id)
            }
        }
        .animation(.easeOut(duration: 0.2), value: adding.waiting?.id)
    }

    // MARK: The wall

    private var wall: some View {
        WallGrid(items: shown) { post, width in tile(post, width) } header: { EmptyView() }
            .scrollDismissesKeyboard(.immediately)
            .overlay {
                if posts.isEmpty {
                    Welcome(reading: isReading) { rescuing = true }
                } else if shown.isEmpty {
                    Text("Nothing with “\(query)”").font(.title3.weight(.medium)).multilineTextAlignment(.center).padding(.horizontal, 40)
                }
            }
    }

    private var shown: [Post] {
        query.isEmpty ? posts : posts.filter { Search.matches(query, text: $0.text, name: $0.name, handle: $0.handle) }
    }

    private func tile(_ post: Post, _ width: CGFloat) -> some View {
        Button {
            if chosen == nil { path = [post] } else { toggle(post) }
        } label: {
            PostImage(canvas: PostCanvas(content: post.content, style: post.style, dark: post.dark ?? (scheme == .dark), look: look), width: width)
                .opacity(chosen.map { $0.contains(post) ? 1 : 0.25 } ?? 1)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(chosen?.contains(post) == true ? .isSelected : [])
        .matchedTransitionSource(id: post.id, in: zoom)
        .contextMenu {
            if chosen == nil {
                Button("Select several", systemImage: "square.grid.2x2") { withAnimation { chosen = [post] } }
                Button("Delete", systemImage: "trash", role: .destructive) { delete(post) }
            }
        }
    }

    /// Everywhere: also from the widget and from the files made to share it.
    private func delete(_ post: Post) {
        Shelf.remove(post.createdAt)
        SharedFiles.clear()
        withAnimation { store.delete(post) }
        do {
            try store.save()
        } catch {
            print("WallView: deleting a post failed: \(error)")
        }
    }

    private func toggle(_ post: Post) {
        withAnimation(.easeOut(duration: 0.2)) {
            if let place = chosen?.firstIndex(of: post) { chosen?.remove(at: place) } else { chosen?.append(post) }
        }
    }

    // MARK: The bar

    /// Glass, because the images scroll under it. The search shows up once the
    /// wall no longer fits on the screen. While a screenshot covers the wall, there's
    /// nothing to search nor to choose.
    @ViewBuilder private var bar: some View {
        if let chosen, adding.waiting == nil {
            HStack {
                round("xmark", "Stop selecting") { withAnimation { self.chosen = nil } }
                Spacer()
                Button { sharing = true } label: {
                    Text("Share \(chosen.count)").fontWeight(.semibold).monospacedDigit().padding(.horizontal, 8).frame(minHeight: 32)
                }
                .buttonStyle(.glass)
                .disabled(chosen.isEmpty)
            }
        } else {
            HStack(spacing: 12) {
                round("gearshape", "Settings") { settings = true }
                if adding.waiting == nil, posts.count > 6 || !query.isEmpty { SearchField(query: $query) } else { Spacer() }
                PhotosPicker(selection: $picked, matching: .screenshots) { symbol("plus") }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .accessibilityLabel("Add a screenshot")
                    .accessibilityValue(isReading ? Text("Reading") : Text(verbatim: ""))
            }
        }
    }

    private func round(_ name: String, _ label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) { symbol(name) }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel(label)
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name).font(.title3.weight(.medium)).frame(width: 32, height: 32)
    }

    // MARK: Opening

    /// The clean image is already on screen: open its editor underneath.
    private func finish(_ capture: Capture) {
        if let post = adding.save(capture, in: store) { open(post) }
        Task {
            // What's underneath changes first, all at once: together, the one that
            // was open could be seen going away.
            try? await Task.sleep(for: .seconds(0.1))
            withAnimation(.easeOut(duration: 0.3)) { adding.next(after: capture) }
        }
    }

    private func open(_ post: Post) {
        query = ""
        chosen = nil
        // Going back from it, the wall is there, even if another one is being read.
        adding.putAside()
        opening = path == [post] ? nil : post
    }

    /// The wall goes first, with the image already in its place. Without that, going
    /// back, the image had nowhere to go and faded away in the middle. It also closes
    /// the one that was open: its screen was used again, in the style of that one.
    private func openUnderneath() async {
        guard let opening else { return }
        go(to: [])
        try? await Task.sleep(for: .seconds(0.05))
        // Another one is opening instead.
        if Task.isCancelled { return }
        go(to: [opening])
        try? await Task.sleep(for: .seconds(0.1))
        if Task.isCancelled { return }
        withAnimation(.easeOut(duration: 0.2)) { self.opening = nil }
    }

    private func go(to place: [Post]) {
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { path = place }
    }
}
