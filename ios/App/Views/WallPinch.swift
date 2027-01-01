import SwiftUI

/// One pinch of the wall, from when the fingers touch until the wall is in its place.
@Observable final class WallPinch {
    struct Fingers: Equatable {
        /// The point between them.
        let middle: CGPoint
        /// How far apart they are now: 2 is twice as much as at the start.
        let grown: CGFloat
    }

    /// Two numbers of columns in a row, and the first one's place in `WallPlan.steps`.
    struct Pair: Equatable {
        let start: Int
        let low: WallLayer, high: WallLayer
    }

    /// The image under the fingers, and which step it was in.
    let held: Int, origin: Int
    private(set) var pair: Pair?
    /// The fingers left, and it goes on its own.
    @ObservationIgnored var isEnding = false

    private let plans: [WallPlan]
    private let first: CGFloat
    /// Where the fingers are: on the screen, and within the image, from 0 to 1.
    private let finger: CGFloat, part: CGFloat
    private let top: CGFloat, edges: EdgeInsets, count: Int
    /// In the feed.
    private let height: (Int) -> CGFloat
    @ObservationIgnored private var heights: [Int: CGFloat] = [:]
    @ObservationIgnored private var tops: [Int: CGFloat] = [:]
    @ObservationIgnored private var layers: [Int: Pair] = [:]

    /// `top`: where the image that's held is on the screen. `grown`: with the fingers already
    /// apart, if the wall was still on its way when they touched.
    init(held: Int, top: CGFloat, finger: CGFloat, grown: CGFloat, plan: WallPlan, edges: EdgeInsets, count: Int, height: @escaping (Int, WallPlan) -> CGFloat) {
        (self.held, self.top, self.edges, self.count) = (held, top, edges, count)
        first = max(grown, 0.01)
        origin = WallPlan.steps.firstIndex(of: plan.columns) ?? 0
        plans = WallPlan.steps.map { WallPlan(columns: $0, screen: plan.screen, dots: plan.dots) }
        let feed = WallPlan(columns: 1, screen: plan.screen, dots: plan.dots), tall = height(held, plan)
        self.height = { height($0, feed) }
        self.finger = min(max(finger, top), top + tall)
        part = (self.finger - top) / tall
    }

    /// Which step it's in, when the images are `grown` times as big: 1.5 is halfway from the
    /// second to the third.
    func step(grown: CGFloat) -> CGFloat {
        let wanted = plans[origin].width * max(grown, 0.01) / first
        let start = plans.indices.dropLast().last { plans[$0].width <= wanted } ?? 0
        let (low, high) = (plans[start].width, plans[start + 1].width)
        return min(CGFloat(plans.count - 1), max(0, CGFloat(start) + log(wanted / low) / log(high / low)))
    }

    /// The two that are seen at this step. When it begins it's still right at one of them, and
    /// it goes to one side or the other.
    func show(around step: CGFloat, isGrowing: Bool = true) {
        let start = min(plans.count - 2, max(0, isGrowing ? Int(step) : Int(step.rounded(.up)) - 1))
        // At the one it left from, either of the two sides will do.
        if let pair, CGFloat(pair.start) <= step, step <= CGFloat(pair.start + 1) { return }
        if layers[start] == nil { layers[start] = Pair(start: start, low: layer(start, beside: start + 1), high: layer(start + 1, beside: start)) }
        pair = layers[start]
    }

    func layer(_ columns: Int) -> WallLayer? { pair.flatMap { [$0.low, $0.high].first { $0.plan.columns == columns } } }

    // MARK: Where things are

    private func tall(_ i: Int, _ plan: WallPlan) -> CGFloat {
        guard plan.isFeed else { return plan.height }
        if let known = heights[i] { return known }
        let found = height(i)
        heights[i] = found
        return found
    }

    /// Where the image that's held ends up in this step.
    private func rest(_ step: Int) -> CGFloat {
        if step == origin { return top }
        if let known = tops[step] { return known }
        let plan = plans[step]
        let found = plan.rest(held, at: ((finger - part * tall(held, plan)) * plan.dots).rounded() / plan.dots, count: count) { tall($0, plan) }
        tops[step] = found
        return found
    }

    private func point(_ step: Int) -> CGPoint {
        let plan = plans[step]
        let middle = plan.side + CGFloat(held % plan.columns) * (plan.width + plan.spacing) + plan.width / 2
        return CGPoint(x: middle, y: rest(step) + part * tall(held, plan))
    }

    /// All that can be seen of it on the way to the one beside, where it's the smallest.
    private func layer(_ step: Int, beside other: Int) -> WallLayer {
        let plan = plans[step], point = point(step), far = self.point(other)
        let scale = min(1, plans[other].width / plan.width)
        let (first, last) = (-edges.top, plan.screen.height + edges.bottom)
        let ends = [first, point.y + (first - far.y) / scale], feet = [last, point.y + (last - far.y) / scale]
        let places = plan.around(held, at: rest(step), from: ends.min()!, to: feet.max()!, count: count) { tall($0, plan) }
        return WallLayer(plan: plan, point: point, places: places)
    }
}
