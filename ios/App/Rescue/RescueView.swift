import Photos
import SwiftData
import SwiftUI

/// The wall filling up by itself with the tweets that were lost among the
/// screenshots. All of them come in unless the person taps them out.
struct RescueView: View {
    @Environment(\.modelContext) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.openURL) private var openURL
    @Query private var posts: [Post]
    @SavedLook private var look
    @State private var rescue = Rescue()
    @State private var problem = false
    @State private var unsaved = false

    private var dark: Bool { scheme == .dark }

    var body: some View {
        Group {
            switch rescue.stage {
            case .asking: Color.clear
            case .denied: denied
            case .looking, .choosing: results
            case .saved: saved
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.wall(dark: dark))
        .buttonStyle(.plain)
        .task { await rescue.start(saved: posts) }
        // A long search would stop when the screen turns off.
        .onChange(of: rescue.stage) { _, stage in UIApplication.shared.isIdleTimerDisabled = stage == .looking }
        .onDisappear {
            rescue.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: Looking and choosing

    private var results: some View {
        WallGrid(items: rescue.found) { item, width in
            tile(item, width)
        } header: {
            header
        }
        .overlay(alignment: .bottomLeading) {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.title3.weight(.medium)).frame(width: 32, height: 32)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel("Close without saving")
            .padding(.leading, 20)
            .padding(.bottom, 8)
        }
        .overlay(alignment: .bottomTrailing) {
            Group {
                if rescue.stage == .looking {
                    Button { rescue.stop() } label: { glassLabel("Stop") }
                } else if !rescue.chosen.isEmpty {
                    Button { save() } label: { glassLabel("Save \(rescue.chosen.count)") }
                }
            }
            .buttonStyle(.glass)
            .padding(.trailing, 20)
            .padding(.bottom, 8)
        }
        .alert("They couldn't be saved", isPresented: $unsaved) { Button("OK") {} } message: { Text("Check that the iPhone has space left.") }
    }

    private func save() {
        do {
            try withAnimation { try rescue.save(in: store) }
        } catch {
            print("RescueView: saving what was found failed: \(error)")
            unsaved = true
        }
    }

    private func glassLabel(_ text: LocalizedStringKey) -> some View {
        Text(text).fontWeight(.semibold).monospacedDigit().padding(.horizontal, 8).frame(minHeight: 32)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            title.font(.largeTitle.bold()).contentTransition(.numericText())
            Group {
                if rescue.stage == .looking {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(rescue.checked) of \(rescue.total). Nothing leaves this iPhone.").monospacedDigit()
                        GettingReady()
                    }
                } else if !rescue.found.isEmpty {
                    Text("Tap the ones you don't want.")
                }
                if rescue.stage == .choosing {
                    if rescue.stuck {
                        Text("The iPhone stopped reading. Close the app, open it and search again: it goes on from here.")
                    } else if rescue.unread > 0 {
                        Text("Couldn't be read: \(rescue.unread). The next search tries again.")
                    }
                    if rescue.limited {
                        Text("Only the photos you gave access to were looked at.")
                    }
                    if !rescue.inCloud.isEmpty {
                        Button { Task { await rescue.lookInCloud() } } label: {
                            Text("\(rescue.inCloud.count) more are only in your iCloud. Look there too")
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.primary)
                                .multilineTextAlignment(.leading)
                                .frame(minHeight: 44)
                                .contentShape(.rect)
                        }
                    }
                }
            }
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.top, 36)
        .padding(.bottom, 12)
    }

    private var title: Text {
        if !rescue.found.isEmpty { return Text("\(rescue.found.count) posts in your screenshots") }
        return rescue.stage == .looking ? Text("Looking through your screenshots") : Text("No new posts in your screenshots")
    }

    private func tile(_ item: Rescue.Found, _ width: CGFloat) -> some View {
        let chosen = !rescue.dropped.contains(item.id)
        return Button { withAnimation(.easeOut(duration: 0.2)) { rescue.toggle(item) } } label: {
            PostImage(canvas: PostCanvas(content: item.post.content, style: item.post.style, dark: dark, look: look), width: width)
                .opacity(chosen ? 1 : 0.25)
        }
        .accessibilityAddTraits(chosen ? .isSelected : [])
        .transition(.opacity)
    }

    // MARK: After saving

    private var saved: some View {
        message("\(rescue.savedIDs.count) posts on your wall", "The screenshots are still in Photos. If you delete them, you can get them back for 30 days in Recently Deleted.") {
            Button { Task { await delete() } } label: { row("Delete \(rescue.savedIDs.count) screenshots") }
            Button { dismiss() } label: { row("Keep them") }
        }
        .alert("They couldn't be deleted", isPresented: $problem) { Button("OK") {} }
    }

    private func delete() async {
        do {
            try await Screenshots.delete(rescue.savedIDs)
            dismiss()
        } catch let error as PHPhotosError where error.code == .userCancelled {
            // They changed their mind in the system's question: stay here.
        } catch {
            print("RescueView: deleting the screenshots failed: \(error)")
            problem = true
        }
    }

    // MARK: No access

    private var denied: some View {
        message("The app can't see your screenshots", "Give it access to Photos in the iPhone's Settings. Nothing leaves this iPhone.") {
            Button { if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) } } label: { row("Open Settings") }
            Button { dismiss() } label: { row("Not now") }
        }
    }

    private func message<Actions: View>(_ title: LocalizedStringKey, _ note: LocalizedStringKey, @ViewBuilder actions: () -> Actions) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.largeTitle.bold())
            Text(note).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 0) { actions() }.padding(.top, 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 28)
    }

    private func row(_ text: LocalizedStringKey) -> some View {
        Text(text).fontWeight(.semibold).frame(minHeight: 48).contentShape(.rect)
    }
}
