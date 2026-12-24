import SwiftUI

/// Why it's taking so long, once it does. Most of the time it takes no space.
struct GettingReady: View {
    /// To read it over the images.
    var onGlass = false
    @State private var slow = false

    var body: some View {
        // A stack, because an empty group wouldn't start the task.
        VStack(spacing: 0) {
            if slow {
                let note = Text("Getting ready to read. It can take a minute the first time, and after an update.").font(.footnote)
                if onGlass {
                    note.padding(.horizontal, 16).padding(.vertical, 12).glassEffect(.regular, in: .rect(cornerRadius: 20))
                } else {
                    note.foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).padding(.top, 8)
                }
            }
        }
        .task {
            while !Task.isCancelled {
                withAnimation { slow = Patience.isSlow }
                do { try await Task.sleep(for: .seconds(1)) } catch { return }   // the view is gone
            }
        }
    }
}
