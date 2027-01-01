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

    func body(content: Content) -> some View {
        content.gesture(TwoFingers(isOn: isOn, changed: changed))
    }
}

/// The pinch of UIKit: it says that it goes along with the scroll, which also follows two
/// fingers and could keep them. Once it begins, what's under them gets no taps.
private struct TwoFingers: UIGestureRecognizerRepresentable {
    let isOn: Bool
    let changed: (WallPinch.Fingers?) -> Void

    final class Together: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ pinch: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { other is UIPanGestureRecognizer }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Together { Together() }

    func makeUIGestureRecognizer(context: Context) -> UIPinchGestureRecognizer {
        let pinch = UIPinchGestureRecognizer()
        pinch.delegate = context.coordinator
        pinch.isEnabled = isOn
        return pinch
    }

    func updateUIGestureRecognizer(_ pinch: UIPinchGestureRecognizer, context: Context) {
        if pinch.isEnabled != isOn { pinch.isEnabled = isOn }
    }

    func handleUIGestureRecognizerAction(_ pinch: UIPinchGestureRecognizer, context: Context) {
        // With one finger left it goes on, but it's not a pinch any more.
        let isPinching = (pinch.state == .began || pinch.state == .changed) && pinch.numberOfTouches > 1
        changed(isPinching ? .init(middle: context.converter.localLocation, grown: pinch.scale) : nil)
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
