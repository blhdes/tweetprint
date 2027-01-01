import SwiftUI

/// What changes while the wall is pinched. Apart from the wall: if the wall read it, it would
/// work itself out again with each move, hidden under what's seen.
@Observable final class WallMoment {
    var pinch: WallPinch?
    /// Which step it's in. Apart from the pinch for the animation that ends it.
    var step: CGFloat = 0
}

/// Two fingers over the wall. Nil when they leave, or if iOS takes them away.
struct WallFingers: ViewModifier {
    let isOn: Bool
    let changed: (WallPinch.Fingers?) -> Void

    @GestureState private var fingers: WallPinch.Fingers?

    func body(content: Content) -> some View {
        content
            .simultaneousGesture(MagnifyGesture(minimumScaleDelta: 0.01).updating($fingers) { now, fingers, _ in fingers = .init(start: now.startLocation, grown: now.magnification) }, isEnabled: isOn)
            .onChange(of: fingers) { _, now in changed(now) }
    }
}

/// While the fingers move, the real wall waits where it was, and it's not seen.
struct WaitsForFingers: ViewModifier {
    let moment: WallMoment
    /// The wall is changed at once, for one that's the same. What isn't the same, little by little.
    var isSoft = false

    func body(content: Content) -> some View {
        content
            .scrollDisabled(moment.pinch != nil)
            .opacity(moment.pinch == nil ? 1 : 0)
            .animation(isSoft ? .easeOut(duration: 0.2) : nil, value: moment.pinch == nil)
    }
}

/// The pinch, only while there is one.
struct WallPinchView<Item: Identifiable, Picture: View>: View {
    let moment: WallMoment
    let items: [Item]
    let dark: Bool
    let picture: (Item, WallPlan) -> Picture

    var body: some View {
        if let pair = moment.pinch?.pair {
            WallStage(low: pair.low, high: pair.high, part: moment.step - CGFloat(pair.start), items: items, dark: dark, picture: picture)
        }
    }
}
