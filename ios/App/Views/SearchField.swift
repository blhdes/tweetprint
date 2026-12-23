import SwiftUI

/// At the bottom, between Settings and "+", where the thumb is.
struct SearchField: View {
    @Binding var query: String
    @FocusState private var writing: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary).accessibilityHidden(true)
            TextField("Search", text: $query)
                .focused($writing)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
            if writing || !query.isEmpty {
                Button {
                    query = ""
                    writing = false
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary).frame(width: 32, height: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Stop searching")
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
        .contentShape(.capsule)
        .onTapGesture { writing = true }
        .glassEffect(.regular.interactive(), in: .capsule)
    }
}
