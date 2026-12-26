import SwiftUI

/// The images in two columns: the wall, and the tweets found in the
/// screenshots before they are saved.
struct WallGrid<Item: Identifiable, Header: View, Tile: View>: View {
    // From the design workshop: wall=6 cornerRadius=9 columns=2 spacing=11
    private let cornerRadius: CGFloat = 9, columns = 2, spacing: CGFloat = 11, side: CGFloat = 16

    let items: [Item]
    /// Gets each item and the width its image has to take.
    @ViewBuilder let tile: (Item, CGFloat) -> Tile
    @ViewBuilder let header: Header

    var body: some View {
        GeometryReader { screen in
            let width = (screen.size.width - 2 * side - spacing * CGFloat(columns - 1)) / CGFloat(columns)
            ScrollView {
                header
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: spacing), count: columns), spacing: spacing) {
                    ForEach(items) { item in
                        tile(item, width).clipShape(.rect(cornerRadius: cornerRadius / CGFloat(columns), style: .continuous))
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 96)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
    }
}

extension Color {
    /// Behind the images: a light gray, or almost black.
    static func wall(dark: Bool) -> Color { Color(white: dark ? 0.06 : 0.94) }
    /// The gray texts of a sheet: on its glass, `.secondary` is too faint in dark.
    static let quiet = Color(.secondaryLabel)
}
