import SwiftUI

/// The whole screen for one thing to say, why, and what can be done about it.
struct Message<Actions: View>: View {
    private let title: LocalizedStringKey, note: LocalizedStringKey
    private let actions: Actions

    init(_ title: LocalizedStringKey, _ note: LocalizedStringKey, @ViewBuilder actions: () -> Actions = { EmptyView() }) {
        (self.title, self.note) = (title, note)
        self.actions = actions()
    }

    var body: some View {
        // It scrolls so that nothing is cut: with large text it's taller than the
        // screen. And out of a scroll view, a title that needs two lines could lose
        // the second one to rounding ("17 Posts an deiner…").
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(.largeTitle.bold())
                Text(note).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 0) { actions }.padding(.top, 12)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)
        }
        // In the middle, while it fits.
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
    }
}
