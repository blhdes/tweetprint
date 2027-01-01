import SwiftUI

/// The images in two columns: the tweets found in the screenshots, before they are saved.
/// The wall itself is `PinchedWall`.
struct WallGrid<Item: Identifiable, Header: View, Tile: View>: View {
    @Environment(\.displayScale) private var dots
    let items: [Item]
    /// Gets each item and the width its image has to take.
    @ViewBuilder let tile: (Item, CGFloat) -> Tile
    @ViewBuilder let header: Header

    var body: some View {
        GeometryReader { screen in
            let plan = WallPlan(columns: WallPlan.usual, screen: screen.size, dots: dots)
            ScrollView {
                header
                WallTiles(items: items, plan: plan) { tile($0, plan.width) }
            }
            .scrollIndicators(.hidden)
        }
    }
}

/// The images, in their columns or one under another from edge to edge.
struct WallTiles<Item: Identifiable, Tile: View>: View {
    let items: [Item]
    let plan: WallPlan
    @ViewBuilder let tile: (Item) -> Tile

    var body: some View {
        Group {
            if plan.isFeed {
                LazyVStack(spacing: 0) { ForEach(items, content: tile) }
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(plan.width), spacing: plan.spacing), count: plan.columns), spacing: plan.spacing) {
                    ForEach(items) { tile($0).frame(height: plan.height, alignment: .top).clipShape(.rect(cornerRadius: plan.radius, style: .continuous)) }
                }
            }
        }
        .padding(.top, plan.top)
        .padding(.bottom, WallPlan.bottom)
        .frame(maxWidth: .infinity)
    }
}

extension Color {
    /// Behind the images: a light gray, or almost black.
    static func wall(dark: Bool) -> Color { Color(white: dark ? 0.06 : 0.94) }
    /// Behind the feed: the same as its posts.
    static func paper(dark: Bool) -> Color { dark ? .black : .white }
    /// The gray texts of a sheet: on its glass, `.secondary` is too faint in dark.
    static let quiet = Color(.secondaryLabel)
}
