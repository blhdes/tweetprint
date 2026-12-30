import CoreGraphics

/// How a post from Instagram is laid out: the photo leads and the words go under it,
/// smaller. From the design workshop: instagram order=photo long=photo tags=keep
/// user=plain photo=0.7 caption=0.65 gap=5 bleed=0 radius=2 align=left
nonisolated struct PhotoFirst {
    /// Of the biggest letter of each style.
    static let letters: CGFloat = 0.65
    /// In u.
    static let gap: CGFloat = 5, radius: CGFloat = 2
    /// Of the space there is: as tall as the photo may be, and as short as it's left.
    private static let share: CGFloat = 0.7, least: CGFloat = 1 / 3

    let fitter: WordFitter
    /// For the photo and the words.
    let space: CGFloat

    /// How tall the photo is. With a long text it gives way until the letters can be read.
    func photoHeight(ratio: CGFloat) -> CGFloat {
        let tall = min(fitter.width * ratio, space * Self.share), least = min(tall, space * Self.least)
        return min(tall, max(least, space - Self.gap * fitter.u - fitter.readableHeight))
    }
}
