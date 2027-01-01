import SwiftUI

/// What's seen while the wall is pinched: it grows or shrinks with the fingers, as a whole,
/// and turns into the one with the next number of columns. What was under the fingers stays
/// under them.
struct WallStage<Item: Identifiable, Picture: View>: View, Animatable {
    /// With more columns, and with fewer.
    let low: WallLayer, high: WallLayer
    /// How far it is from one to the other, from 0 to 1.
    var part: CGFloat
    let items: [Item]
    let dark: Bool
    let picture: (Item, WallPlan) -> Picture

    var animatableData: CGFloat {
        get { part }
        set { part = newValue }
    }

    var body: some View {
        let width = low.plan.width * pow(high.plan.width / low.plan.width, part)
        let point = CGPoint(x: low.point.x + (high.point.x - low.point.x) * part, y: low.point.y + (high.point.y - low.point.y) * part)
        let soft = part * part * (3 - 2 * part)
        // One comes in over the other, and only then the other one goes: together, the gray
        // behind would show through.
        ZStack(alignment: .topLeading) {
            Color.wall(dark: dark)
                .overlay(Color.paper(dark: dark).opacity(high.plan.isFeed ? soft : 0))
                .ignoresSafeArea()
            tiles(of: low, width, point).opacity(min(1, 2 - 2 * soft))
            tiles(of: high, width, point).opacity(min(1, 2 * soft))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func tiles(of layer: WallLayer, _ width: CGFloat, _ point: CGPoint) -> some View {
        let scale = width / layer.plan.width
        return LayerTiles(layer: layer, items: items, picture: picture)
            .equatable()
            // As one thing: each image fading on its own, its letters would go before its paper.
            .compositingGroup()
            .scaleEffect(scale, anchor: .topLeading)
            .offset(x: point.x - scale * layer.point.x, y: point.y - scale * layer.point.y)
    }
}

/// The wall with one number of columns, still: what can be seen of it on the way.
nonisolated struct WallLayer: Equatable {
    let plan: WallPlan
    /// What's held by the fingers, where it is when this one is at rest.
    let point: CGPoint
    let places: [WallPlan.Place]
}

/// Drawn once for each pinch. After that it only moves, as a whole.
private struct LayerTiles<Item: Identifiable, Picture: View>: View, Equatable {
    let layer: WallLayer
    let items: [Item]
    let picture: (Item, WallPlan) -> Picture

    nonisolated static func == (one: Self, other: Self) -> Bool { one.layer == other.layer }

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(layer.places) { place in
                if items.indices.contains(place.id) {
                    picture(items[place.id], layer.plan)
                        .frame(height: place.frame.height, alignment: .top)
                        .clipShape(.rect(cornerRadius: layer.plan.radius, style: .continuous))
                        .offset(x: place.frame.minX, y: place.frame.minY)
                }
            }
        }
        .frame(width: layer.plan.screen.width, height: layer.plan.screen.height, alignment: .topLeading)
    }
}
