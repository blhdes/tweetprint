import PhotosUI
import SwiftData
import SwiftUI

/// The front page: every saved image, together, and first of all the new screenshots
/// that are still to be cleaned, one at a time. The first time, `Welcome`.
/// From the design workshop: home wall=next add=label open=wall
struct WallView: View {
    @Environment(\.modelContext) private var store
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @SavedLook private var look
    @Query(sort: \Post.createdAt, order: .reverse) private var posts: [Post]
    @Namespace private var zoom
    @State private var path: [Post] = []
    /// The image that's opening, unless it was tapped on the wall. It covers
    /// everything until its screen is underneath.
    @State private var opening: Post?
    @State private var adding = Adding()
    @State private var new = NewScreenshots()
    /// The one that waits was tapped: until it's saved, no other takes its place.
    @State private var cleaning = false
    @State private var picked: PhotosPickerItem?
    @State private var query = ""
    @State private var searching = false
    /// The tweets to share together, in the order they were tapped. Nil when
    /// not choosing.
    @State private var chosen: [Post]?
    @State private var sharing = false
    @State private var settings = false
    @State private var rescuing = false
    /// Waits for Settings to close: two screens can't open at once.
    @State private var rescueNext = false
    @State private var track = WallTrack()
    @State private var isGoingDown = false

    var body: some View {
        NavigationStack(path: $path) {
            wall
                .background(Color.wall(dark: scheme == .dark))
                .overlay { waiting }
                .overlay(alignment: .bottom) {
                    VStack(spacing: 12) {
                        if isReading { GettingReady(onGlass: true).multilineTextAlignment(.center) }
                        if !isWelcome || isReading { bar.dynamicTypeSize(...DynamicTypeSize.overImage).stepsAside(while: isBarAside).away(while: settings) }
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
        .task(id: Looking(isIdle: isIdle, post: posts.first?.id, screenshot: new.newest, waiting: new.first?.id)) { if isIdle { await new.look(saved: posts) } }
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
            // Whatever was open closes: the image takes the whole screen.
            (settings, rescuing, sharing, opening) = (false, false, false, nil)
            go(to: [])
            Task {
                Errand.shared.cleanLast = false
                if let post = await adding.cleanLast(saved: posts) { open(post) }
            }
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

    // MARK: The new screenshots

    private struct Looking: Equatable {
        let isIdle: Bool
        let post: PersistentIdentifier?, screenshot: String?, waiting: UUID?
    }

    /// Nothing else is being added, which could be the same one.
    private var isIdle: Bool {
        phase == .active && !adding.isBusy && !cleaning && !rescuing && !Errand.shared.cleanLast
    }

    /// Once it's saved, its image is already in the same place.
    private var waitingToClean: Capture? {
        guard query.isEmpty, let capture = new.first, posts.first?.screenshot != capture.screenshot else { return nil }
        return capture
    }

    // MARK: The wall

    private enum Tile: Identifiable {
        case waiting(Capture), post(Post)
        var id: AnyHashable {
            switch self {
            case .waiting(let capture): capture.id
            case .post(let post): post.id
            }
        }
    }

    private var isWelcome: Bool { posts.isEmpty && waitingToClean == nil }

    private var wall: some View {
        PinchedWall(items: (waitingToClean.map { [.waiting($0)] } ?? []) + shown.map(Tile.post), canPinch: !cleaning && !isWelcome, track: track, isGoingDown: $isGoingDown, height: height, prepare: prepare) { item, plan in
            switch item {
            case .waiting(let capture): waitingTile(capture, plan)
            case .post(let post): tile(post, plan)
            }
        } picture: { item, plan in
            switch item {
            case .waiting(let capture): WaitingPicture(capture: capture, width: plan.width, height: height(item, plan))
            case .post(let post): PostPicture(post: post, plan: plan, chosen: chosen)
            }
        }
            .animation(.easeOut(duration: 0.3), value: new.first?.id)
            .scrollDismissesKeyboard(.immediately)
            .overlay {
                if isWelcome {
                    Welcome(picked: $picked, reading: isReading, underSettings: settings) { settings = true } findPosts: { rescuing = true }
                } else if shown.isEmpty, !query.isEmpty {
                    Text("Nothing with “\(query)”").font(.title3.weight(.medium)).multilineTextAlignment(.center).padding(.horizontal, 40)
                }
            }
    }

    private var shown: [Post] {
        query.isEmpty ? posts : posts.filter { Search.matches(query, text: $0.text, name: $0.name, handle: $0.handle) }
    }

    private func canvas(_ post: Post) -> FeedCanvas { FeedCanvas(content: post.content, style: post.style, dark: post.dark ?? (scheme == .dark), look: look) }

    private func height(_ item: Tile, _ plan: WallPlan) -> CGFloat {
        guard plan.isFeed else { return plan.height }
        return switch item {
        case .waiting: WaitingTile.feedHeight(plan.width)
        case .post(let post): canvas(post).height(at: plan.width)
        }
    }

    /// Without opening the photos only for this: the ones that lead have few words.
    private func prepare(_ item: Tile) {
        guard case .post(let post) = item, post.photo == nil else { return }
        _ = canvas(post)
        _ = PostCanvas(content: post.content, style: post.style, dark: false, look: look).letterSize
    }

    private func waitingTile(_ capture: Capture, _ plan: WallPlan) -> some View {
        WaitingTile(capture: capture, width: plan.width, isFeed: plan.isFeed) { cleaning = true } save: {
            defer { cleaning = false }
            return adding.save(capture, in: store) != nil
        }
            .opacity(chosen == nil ? 1 : 0.25)
            .disabled(chosen != nil)
            .contextMenu {
                if chosen == nil { Button("Hide", systemImage: "eye.slash") { withAnimation { new.hide() } } }
            }
    }

    private func tile(_ post: Post, _ plan: WallPlan) -> some View {
        PostTile(post: post, plan: plan, chosen: chosen) {
            if track.isPinching { return }
            if chosen == nil { path = [post] } else { toggle(post) }
        } selectSeveral: {
            withAnimation { chosen = [post] }
        } delete: {
            delete(post)
        }
        .matchedTransitionSource(id: post.id, in: zoom)
    }

    /// Everywhere: also from the widget and from the files made to share it.
    private func delete(_ post: Post) {
        Shelf.remove(post.createdAt)
        // Its screenshot is still in Photos, but it doesn't come back to the wall.
        if let screenshot = post.screenshot { NewScreenshots.hide([screenshot]) }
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

    /// In the feed, while going down. With VoiceOver it's always there.
    private var isBarAside: Bool { isGoingDown && chosen == nil && !searching && !isReading && !isVoiceOverOn }

    /// While a screenshot covers the wall, there's nothing to search nor to choose.
    @ViewBuilder private var bar: some View {
        if let chosen, adding.waiting == nil {
            ChoosingBar(count: chosen.count) { sharing = true } stop: { withAnimation { self.chosen = nil } }
        } else {
            WallBar(picked: $picked, query: $query, searching: $searching, canSearch: adding.waiting == nil && (posts.count > 6 || !query.isEmpty), isReading: isReading) { settings = true }
        }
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
        (query, searching, chosen) = ("", false, nil)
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
