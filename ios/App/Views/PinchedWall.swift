import SwiftUI

/// The wall. Two fingers change its columns, like in Photos, and with only one it's a feed.
/// It stays as it was left. Where each image goes is in `WallPlan`, and what's seen while
/// the fingers move, in `WallStage`.
struct PinchedWall<Item: Identifiable, Tile: View, Picture: View>: View {
    let items: [Item]
    /// Not while an image is being cleaned in its place.
    let canPinch: Bool
    let track: WallTrack
    /// The buttons at the foot step aside while going down the feed.
    @Binding var isGoingDown: Bool
    /// How tall one is: in the feed, each one has its own.
    let height: (Item, WallPlan) -> CGFloat
    /// Measures the words of one that's about to be seen, while nothing moves.
    let prepare: (Item) -> Void
    @ViewBuilder let tile: (Item, WallPlan) -> Tile
    /// Only what's seen of it, for while the fingers move.
    @ViewBuilder let picture: (Item, WallPlan) -> Picture

    @AppStorage(WallPlan.key) private var saved = WallPlan.usual
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var isStill
    @Environment(\.displayScale) private var dots
    /// Not read in `body`: see `WallMoment`.
    @State private var moment = WallMoment()
    @State private var position = ScrollPosition()
    /// The first one on screen, to prepare the ones around it, and how far down that was.
    @State private var near = 0
    @State private var prepared: CGFloat = 0

    private var columns: Int { WallPlan.steps.contains(saved) ? saved : WallPlan.usual }
    private var dark: Bool { scheme == .dark }

    var body: some View {
        GeometryReader { area in
            let plan = WallPlan(columns: columns, screen: area.size, dots: dots)
            ScrollViewReader { finder in
                ScrollView {
                    WallTiles(items: items, plan: plan) { item in
                        tile(item, plan)
                            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(WallTrack.space)) } action: { track.frames[AnyHashable(item.id)] = $0 }
                            .onAppear { track.shown.insert(AnyHashable(item.id)) }
                            .onDisappear { track.shown.remove(AnyHashable(item.id)) }
                            .accessibilityZoomAction { zoom($0.direction, from: item, plan, finder) }
                    }
                }
                .scrollPosition($position)
                .scrollIndicators(.hidden)
                .onScrollGeometryChange(for: WallTrack.Scroll.self) { WallTrack.Scroll($0, height: plan.screen.height) } action: { old, new in scrolled(from: old, to: new, plan) }
                .modifier(WaitsForFingers(moment: moment))
                .overlay(alignment: .topLeading) { WallPinchView(moment: moment, items: items, dark: dark, picture: picture) }
                .overlay(alignment: .top) { if plan.isFeed { UnderTheClock(dark: dark, height: area.safeAreaInsets.top).modifier(WaitsForFingers(moment: moment, isSoft: true)) } }
                .coordinateSpace(.named(WallTrack.space))
                .contentShape(.rect)
                .modifier(WallFingers(isOn: canPinch && items.count > 1) { now in
                    if let now { move(now, plan, area.safeAreaInsets) } else { release(finder) }
                })
            }
            .background { (plan.isFeed ? Color.paper(dark: dark) : .wall(dark: dark)).ignoresSafeArea() }
            .onChange(of: columns, initial: true) { isGoingDown = false }
        }
        .task(id: Preparing(near: near, count: items.count)) { await prepareAround() }
    }

    // MARK: Pinching

    private func move(_ now: WallPinch.Fingers, _ plan: WallPlan, _ edges: EdgeInsets) {
        if moment.pinch == nil {
            guard !items.isEmpty else { return }
            let pinch = start(now, plan, edges)
            pinch.show(around: CGFloat(pinch.origin), isGrowing: now.grown >= 1)
            (moment.pinch, moment.step) = (pinch, CGFloat(pinch.origin))
        }
        // Still on its way to where the last one left it.
        guard let pinch = moment.pinch, !pinch.isEnding else { return }
        track.lastTouch = .now
        let wanted = pinch.step(grown: now.grown)
        pinch.show(around: wanted)
        moment.step = wanted
    }

    private func start(_ now: WallPinch.Fingers, _ plan: WallPlan, _ edges: EdgeInsets) -> WallPinch {
        let finger = now.middle
        // The nearest of the ones on screen. It can't be worked out: in a long wall, iOS puts
        // each row some points away from where it would go.
        let far = { (place: CGRect) in max(place.minY - finger.y, finger.y - place.maxY, 0) + max(place.minX - finger.x, finger.x - place.maxX, 0) }
        let nearest = items.enumerated().compactMap { i, item in track.place(of: item.id, in: plan).map { (i, $0) } }.min { far($0.1) < far($1.1) }
        let (index, top) = nearest.map { ($0.0, $0.1.minY) } ?? (0, plan.top)
        return WallPinch(held: index, top: top, finger: finger.y, grown: now.grown, plan: plan, edges: edges, count: items.count) { height(items[$0], $1) }
    }

    /// A third of the way is enough, in whichever direction it was going.
    private func release(_ finder: ScrollViewProxy) {
        guard let pinch = moment.pinch, !pinch.isEnding else { return }
        guard let pair = pinch.pair else { return moment.pinch = nil }
        let part = moment.step - CGFloat(pair.start), isGrowing = moment.step > CGFloat(pinch.origin)
        end(pinch, at: pair.start + (part > (isGrowing ? 0.33 : 0.67) ? 1 : 0), finder)
    }

    private func end(_ pinch: WallPinch, at target: Int, _ finder: ScrollViewProxy) {
        pinch.isEnding = true
        // Not a spring: it says it has ended when there's still a bit to go, and that's a jump.
        withAnimation(isStill ? .easeOut(duration: 0.15) : .timingCurve(0.2, 0.8, 0.3, 1, duration: 0.34)) { moment.step = CGFloat(target) } completion: {
            track.lastTouch = .now
            guard target != pinch.origin, let layer = pinch.layer(WallPlan.steps[target]) else { return moment.pinch = nil }
            // Where they are now is no use: with the other columns, each one says it again.
            track.frames = [:]
            saved = layer.plan.columns
            Task {
                await land(on: layer, pinch, finder)
                moment.pinch = nil
            }
        }
    }

    /// The real wall goes where the one that was pinched ended, still under it. Nobody knows
    /// how far down an image is until it's drawn, so it's looked for and then corrected.
    private func land(on layer: WallLayer, _ pinch: WallPinch, _ finder: ScrollViewProxy) async {
        guard let wanted = layer.places.first(where: { $0.id == pinch.held })?.frame.minY, items.indices.contains(pinch.held) else { return }
        let id = items[pinch.held].id
        var down: CGFloat?, isThere = false
        finder.scrollTo(id, anchor: .top)
        let end = ContinuousClock.now + .seconds(1)
        while ContinuousClock.now < end {
            try? await Task.sleep(for: .milliseconds(16))
            guard let now = track.frames[AnyHashable(id)]?.minY else { continue }
            // A bit over half a dot: closer than that, iOS can't.
            if abs(now - wanted) < 0.6 / layer.plan.dots {
                // Twice: the first time, the wall could still be about to move.
                if isThere { return }
                isThere = true
                continue
            }
            isThere = false
            down = (down ?? track.scroll.top) + now - wanted
            position.scrollTo(y: down!)
        }
        print("PinchedWall: the wall didn't get to its place with \(layer.plan.columns) columns")
    }

    // MARK: VoiceOver

    /// It can't pinch: its own gesture to zoom goes one step at a time.
    private func zoom(_ direction: AccessibilityZoomGestureAction.Direction, from item: Item, _ plan: WallPlan, _ finder: ScrollViewProxy) {
        guard canPinch, moment.pinch == nil, let now = WallPlan.steps.firstIndex(of: plan.columns) else { return }
        let next = now + (direction == .zoomIn ? 1 : -1)
        guard WallPlan.steps.indices.contains(next) else { return }
        saved = WallPlan.steps[next]
        finder.scrollTo(item.id, anchor: .center)
        AccessibilityNotification.Announcement(saved == 1 ? String(localized: "One post at a time") : String(localized: "\(saved) columns")).post()
    }

    // MARK: Scrolling

    private func scrolled(from old: WallTrack.Scroll, to new: WallTrack.Scroll, _ plan: WallPlan) {
        track.scroll = new
        if abs(new.top - prepared) > 1_500 {
            prepared = new.top
            near = items.firstIndex { track.shown.contains(AnyHashable($0.id)) } ?? 0
        }
        guard plan.isFeed, moment.pinch == nil else { return }
        // At the ends it bounces, and that isn't going anywhere.
        if new.top < 40 { if isGoingDown { isGoingDown = false } } else if new.top < new.most, abs(new.top - old.top) > 3, isGoingDown != (new.top > old.top) { isGoingDown.toggle() }
    }

    private struct Preparing: Equatable { let near: Int, count: Int }

    /// Pinching shows up to eighty images at once. Measured one by one while nobody waits,
    /// the fingers don't have to.
    private func prepareAround() async {
        for i in items.indices.sorted(by: { abs($0 - near) < abs($1 - near) }).prefix(150) {
            try? await Task.sleep(for: .milliseconds(8))
            if Task.isCancelled || !items.indices.contains(i) { return }
            if moment.pinch == nil { prepare(items[i]) }
        }
    }
}

/// What the wall needs to remember without drawing itself again.
final class WallTrack {
    static let space = "wall"

    nonisolated struct Scroll: Equatable {
        /// How far down it is, and how far it can go.
        var top: CGFloat = 0, most: CGFloat = 0

        init() {}
        init(_ now: ScrollGeometry, height: CGFloat) {
            (top, most) = (now.contentOffset.y + now.contentInsets.top, now.contentSize.height - height)
        }
    }

    var scroll = Scroll()
    /// Where each image was the last time it moved, and the ones that are there now. Apart:
    /// one that goes and comes back to the same place doesn't say where it is again.
    var frames: [AnyHashable: CGRect] = [:]
    var shown: Set<AnyHashable> = []
    var lastTouch = Date.distantPast
    /// A finger that leaves after pinching isn't a tap.
    var isPinching: Bool { lastTouch.timeIntervalSinceNow > -0.35 }

    /// Where it is on screen. With another width, it's from before the last pinch.
    func place(of id: some Hashable, in plan: WallPlan) -> CGRect? {
        guard shown.contains(AnyHashable(id)), let frame = frames[AnyHashable(id)], abs(frame.width - plan.width) < 0.5 else { return nil }
        return frame
    }
}

/// The feed goes under the iPhone's clock, which has to be read.
private struct UnderTheClock: View {
    let dark: Bool
    let height: CGFloat

    var body: some View {
        Rectangle().fill(.ultraThinMaterial)
            .overlay(Color.paper(dark: dark).opacity(0.5))
            .mask(LinearGradient(stops: [.init(color: .black, location: 0.55), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
            .frame(height: height + 14)
            .offset(y: -height)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
