import PhotosUI
import SwiftUI

/// The buttons at the foot of the wall. Glass, because the images scroll under them,
/// but for the main one. From the design workshop: home add=label
struct WallBar: View {
    @Binding var picked: PhotosPickerItem?
    @Binding var query: String
    @Binding var searching: Bool
    /// The search shows up once the wall no longer fits on the screen.
    let canSearch: Bool
    let isReading: Bool
    let openSettings: () -> Void

    var body: some View {
        if searching, canSearch {
            SearchField(query: $query) { searching = false }
        } else {
            HStack(spacing: 12) {
                RoundButton(symbol: "gearshape", label: "Settings", action: openSettings)
                if canSearch { RoundButton(symbol: "magnifyingglass", label: "Search") { searching = true } }
                // With large letters its name doesn't fit beside the others. The whole button is
                // tried, not what's in it: measured to the dot, its own name didn't fit.
                ViewThatFits(in: .horizontal) {
                    add { Text("Add screenshot").lineLimit(1).fixedSize() }
                    add { Image(systemName: "plus").font(.title3.weight(.semibold)) }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private func add(_ name: () -> some View) -> some View {
        PhotosPicker(selection: $picked, matching: .screenshots, label: name)
            .buttonStyle(.solid)
            .accessibilityLabel("Add screenshot")
            .accessibilityValue(isReading ? Text("Reading") : Text(verbatim: ""))
    }
}

/// The same place while several are being chosen.
struct ChoosingBar: View {
    let count: Int
    let share: () -> Void
    let stop: () -> Void

    var body: some View {
        HStack {
            RoundButton(symbol: "xmark", label: "Stop selecting", action: stop)
            Spacer()
            Button(action: share) {
                Text("Share \(count)").fontWeight(.semibold).monospacedDigit().padding(.horizontal, 8).frame(minHeight: 32)
            }
            .buttonStyle(.glass)
            .disabled(count == 0)
        }
    }
}

private struct RoundButton: View {
    let symbol: String
    let label: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.title3.weight(.medium)).frame(width: 32, height: 32)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel(label)
    }
}
