import CoreGraphics

/// Where each image of the wall goes, with each number of columns. With only one, the posts go
/// one under another from edge to edge, as a feed, each as tall as what it says.
/// From the design workshop: wall levels=1,2,3,5 start=2 effect=follow feed=natural air=28
/// margin=24 line=none photo=bleed letters=same tone=own bar=hide top=soft remember=yes
/// spacing=11
nonisolated struct WallPlan: Equatable {
    /// From the smallest images to the biggest: the order in which the fingers part.
    static let steps = [5, 3, 2, 1]
    static let usual = 2, key = "wallColumns"

    /// One of the images, by its place in the list.
    struct Place: Equatable, Identifiable {
        let id: Int
        let frame: CGRect
    }

    let columns: Int
    /// What's seen of the wall, without what the clock and the foot of the iPhone take.
    let screen: CGSize
    /// Dots of the screen in each point. iOS puts each row on a whole one: with other heights,
    /// each row of a long wall would be a bit further from where it's expected.
    var dots: CGFloat = 3

    var isFeed: Bool { columns == 1 }
    var side: CGFloat { isFeed ? 0 : 16 }
    /// With two columns, spacing=11 cornerRadius=4.5. With more, smaller.
    var spacing: CGFloat { isFeed ? 0 : (22 / CGFloat(columns) * dots).rounded() / dots }
    var radius: CGFloat { isFeed ? 0 : 9 / CGFloat(columns) }
    /// Over the first ones, and under the last ones, where the buttons are.
    var top: CGFloat { isFeed ? 0 : 12 }
    static let bottom: CGFloat = 96

    var width: CGFloat { (screen.width - 2 * side - spacing * CGFloat(columns - 1)) / CGFloat(columns) }
    /// In the feed each one has its own.
    var height: CGFloat { (width * 1.25 * dots).rounded(.down) / dots }
    private var step: CGFloat { height + spacing }

    /// How far down the whole wall it is. Not in the feed: there each one has its height.
    func distance(to index: Int) -> CGFloat { top + CGFloat(index / columns) * step }

    /// Where the top of one can be on the screen, if it's wanted at `y`: the wall doesn't go
    /// past its first one, nor past its last one.
    func rest(_ index: Int, at y: CGFloat, count: Int, height: (Int) -> CGFloat) -> CGFloat {
        guard isFeed else {
            let above = distance(to: index), whole = distance(to: count - 1) + self.height + Self.bottom
            return above - min(max(0, above - y), max(0, whole - screen.height))
        }
        var y = y, below = y + Self.bottom, next = index
        while next < count, below < screen.height { (below, next) = (below + height(next), next + 1) }
        y += max(0, screen.height - below)
        var above: CGFloat = 0, last = index
        while last > 0, above < y { (above, last) = (above + height(last - 1), last - 1) }
        return min(y, above)
    }

    /// The ones between two heights, when the top of one of them is at `y`.
    func around(_ index: Int, at y: CGFloat, from first: CGFloat, to last: CGFloat, count: Int, height: (Int) -> CGFloat) -> [Place] {
        guard isFeed else {
            let start = y - distance(to: index) + top
            let rows = max(0, Int(((first - start) / step).rounded(.down)))...max(0, Int(((last - start) / step).rounded(.down)))
            return (min(count, rows.lowerBound * columns)..<min(count, (rows.upperBound + 1) * columns)).map { i in
                Place(id: i, frame: CGRect(x: side + CGFloat(i % columns) * (width + spacing), y: start + CGFloat(i / columns) * step, width: width, height: self.height))
            }
        }
        func place(_ i: Int, _ y: CGFloat) -> Place { Place(id: i, frame: CGRect(x: 0, y: y, width: width, height: height(i))) }
        var all = [place(index, y)]
        while let above = all.first, above.id > 0, above.frame.minY > first { all.insert(place(above.id - 1, above.frame.minY - height(above.id - 1)), at: 0) }
        while let below = all.last, below.id < count - 1, below.frame.maxY < last { all.append(place(below.id + 1, below.frame.maxY)) }
        return all
    }
}
