import SwiftUI

/// In the place of the buttons, where the thumb is, from the moment they ask for it.
struct SearchField: View {
    @Binding var query: String
    let close: () -> Void
    @FocusState private var writing: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary).accessibilityHidden(true)
            TextField("Search", text: $query)
                .focused($writing)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
            Button {
                query = ""
                close()
            } label: {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary).frame(width: 32, height: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Stop searching")
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .contentShape(.capsule)
        .onTapGesture { writing = true }
        .glassEffect(.regular.interactive(), in: .capsule)
        .onAppear { writing = true }
        // Put away without having written anything: the buttons come back.
        .onChange(of: writing) { _, writing in if !writing, query.isEmpty { close() } }
    }
}
