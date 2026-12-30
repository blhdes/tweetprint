import SwiftUI

/// The words and the author, to fix what was read wrong. Light or dark as the iPhone,
/// whatever the post is: the keyboard always is.
struct CorrectView: View {
    @Bindable var post: Post

    @Environment(\.dismiss) private var dismiss
    @FocusState private var writing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            TextEditor(text: $post.text)
                .font(.title2.weight(.medium))
                .scrollContentBackground(.hidden)
                .contentMargins(.horizontal, 0)
                .padding(.horizontal, -5)   // the editor's own inner margin
                .focused($writing)
                .accessibilityLabel("Text")
            // In Instagram there's only the user.
            if !post.isInstagram { TextField("Name", text: $post.name).frame(minHeight: 44) }
            HStack(spacing: 0) {
                if !post.isInstagram { Text(verbatim: "@").foregroundStyle(.secondary) }
                TextField("user", text: $post.handle)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .frame(minHeight: 44)
                Button("Done") {
                    post.save()
                    dismiss()
                }
                    .fontWeight(.semibold)
                    .frame(minHeight: 44)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 8)
        .onAppear { writing = true }
        .onChange(of: post.text) { old, new in post.phrase = post.phrase.flatMap { PhrasePicker.follow($0, from: old, to: new) } }
    }
}
