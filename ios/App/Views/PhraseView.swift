import SwiftUI

/// All the words, big, to keep only a part: a tap takes a sentence, and a finger
/// along the words takes those. The post is saved whole.
struct PhraseView: View {
    // From the design workshop: pick=both mark=dim dim=0.35 cut=off
    private let dim = 0.35

    let post: Post
    let dark: Bool

    private enum Stage { case coming, choosing, leaving, gone }

    @Environment(\.dismiss) private var dismiss
    @SavedLook private var look
    @State private var picker: PhrasePicker
    @State private var chosen: Range<String.Index>?
    @State private var place: PhrasePlace?
    @State private var stage = Stage.coming
    /// The finger has moved: it isn't a tap any more.
    @State private var sliding = false

    init(post: Post, dark: Bool) {
        self.post = post
        self.dark = dark
        let picker = PhrasePicker(post.text)
        _picker = State(initialValue: picker)
        _chosen = State(initialValue: post.phrase.flatMap { picker.text.range(of: $0, options: .literal) })
    }

    /// From here to the end, only what's kept is left on screen.
    private var isLeaving: Bool { stage == .leaving || stage == .gone }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Tap a sentence, or drag across the words.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .opacity(isLeaving ? 0 : 1)
                .accessibilitySortPriority(2)
            Color.clear
                .onGeometryChange(for: CGSize.self) { $0.size } action: { place = PhrasePlace(picker, in: $0, font: look.font) }
                .overlay(alignment: .topLeading) { if let place { words(place) } }
            HStack {
                Button { close(keeping: nil) } label: { Text("Whole post").frame(minHeight: 44).contentShape(.rect) }
                Spacer()
                Button { close(keeping: chosen) } label: { Text("Done").fontWeight(.semibold).frame(minHeight: 44).contentShape(.rect) }
            }
            .opacity(isLeaving ? 0 : 1)
        }
        // The room is for the words, and those have their own size.
        .dynamicTypeSize(...DynamicTypeSize.overImage)
        .buttonStyle(.plain)
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .foregroundStyle(dark ? Color.white : .black)
        .background(dark ? Color.black : .white)
        .opacity(stage == .coming || stage == .gone ? 0 : 1)
        .allowsHitTesting(stage == .choosing)
        .presentationBackground(.clear)
        .ownLook(dark: post.dark)   // for the clock
        #if APP_SANDBOX
        .statusBarHidden(SandboxStart.isForTheStore)
        #endif
        .onAppear { withAnimation(.easeOut(duration: 0.3)) { stage = .choosing } }
    }

    // MARK: The words

    private func words(_ place: PhrasePlace) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(place.sentences) { sentence in
                ZStack(alignment: .topLeading) {
                    ForEach(sentence.pieces) { piece in
                        OneLine(text: AttributedString(piece.text), face: place.face, size: place.size)
                            .fixedSize()
                            .opacity(opacity(piece.word))
                            .offset(x: piece.frame.minX - sentence.frame.minX, y: piece.frame.minY - sentence.frame.minY)
                    }
                }
                .frame(width: sentence.frame.width, height: sentence.frame.height, alignment: .topLeading)
                // VoiceOver goes by sentences, in order, and then to the buttons.
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: String(picker.text[sentence.range])))
                .accessibilityAddTraits(chosen?.overlaps(sentence.range) == true ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction { choose(sentence.range) }
                .contentShape(.accessibility, Path { path in sentence.boxes.forEach { path.addRect($0) } })
                .accessibilityActivationPoint(CGPoint(x: sentence.boxes[0].midX, y: sentence.boxes[0].midY))
                .accessibilitySortPriority(1 / Double(sentence.id))
                .offset(x: sentence.frame.minX, y: sentence.frame.minY)
            }
        }
        .accessibilityElement(children: .contain)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .contentShape(.rect)
        .gesture(finger(on: place))
    }

    private func opacity(_ word: Range<String.Index>) -> Double {
        guard let chosen, !chosen.contains(word.lowerBound) else { return 1 }
        return isLeaving ? 0 : dim
    }

    private func finger(on place: PhrasePlace) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { touch in
                if touch.translation == .zero { sliding = false }
                guard sliding || hypot(touch.translation.width, touch.translation.height) > 8 else { return }
                sliding = true
                guard let from = place.word(at: touch.startLocation), let to = place.word(at: touch.location) else { return }
                choose(min(from.lowerBound, to.lowerBound)..<max(from.upperBound, to.upperBound))
            }
            .onEnded { touch in
                if !sliding, let word = place.word(at: touch.startLocation) { choose(picker.sentence(with: word)) }
                sliding = false
            }
    }

    private func choose(_ range: Range<String.Index>) {
        guard range != chosen else { return }
        withAnimation(.easeOut(duration: 0.2)) { chosen = range }
    }

    // MARK: Closing

    /// What's left over goes away first, as when a screenshot is cleaned, and
    /// then this screen, with the image already changed underneath.
    private func close(keeping range: Range<String.Index>?) {
        withAnimation(.easeOut(duration: 0.3)) {
            chosen = range
            stage = .leaving
        } completion: {
            post.phrase = range.flatMap(picker.phrase)
            post.save()
            withAnimation(.easeOut(duration: 0.3)) { stage = .gone } completion: {
                var still = Transaction()
                still.disablesAnimations = true
                withTransaction(still) { dismiss() }
            }
        }
    }
}

/// Where each word goes, with all of them as big as they fit.
struct PhrasePlace {
    /// A word, or the part of it that's in this line.
    struct Piece: Identifiable {
        let id: Int
        let word: Range<String.Index>
        let text: String
        let frame: CGRect
    }
    struct Sentence: Identifiable {
        let id: Int
        let range: Range<String.Index>
        var pieces: [Piece]
        var frame: CGRect { pieces.reduce(.null) { $0.union($1.frame) } }
        /// Only its own words, from the corner of `frame`: two sentences can share a line.
        var boxes: [CGRect] { pieces.map { $0.frame.offsetBy(dx: -frame.minX, dy: -frame.minY) } }
    }

    let face: Typeface
    let size: CGFloat
    private(set) var sentences: [Sentence] = []

    init(_ picker: PhrasePicker, in space: CGSize, font: FontChoice) {
        face = Typeface(choice: font.or(.sanFrancisco), weight: .medium, leading: 0.63)
        let text = picker.text, fitter = WordFitter(text: text, face: face, width: space.width, u: 1)
        let fitted = fitter.fit(height: space.height, room: space.height, max: 26, isBalanced: false)
        size = fitted.size
        var (next, id) = (text.startIndex, 0)
        for (row, line) in fitted.lines.enumerated() where !line.isEmpty {
            guard let found = text.range(of: line, options: .literal, range: next..<text.endIndex) else { continue }
            next = found.upperBound
            let written = fitter.line(line, at: size), top = CGFloat(row) * (FittedWords.capHeight + face.leading) * size
            func x(_ place: String.Index) -> CGFloat { CTLineGetOffsetForStringIndex(written, text[found.lowerBound..<place].utf16.count, nil) }
            for word in picker.words where word.overlaps(found) {
                let part = word.clamped(to: found), sentence = picker.sentence(with: word)
                let piece = Piece(id: id, word: word, text: String(text[part]), frame: CGRect(x: x(part.lowerBound), y: top, width: x(part.upperBound) - x(part.lowerBound), height: FittedWords.capHeight * size))
                id += 1
                if sentences.last?.range == sentence { sentences[sentences.count - 1].pieces.append(piece) } else { sentences.append(Sentence(id: id, range: sentence, pieces: [piece])) }
            }
        }
    }

    /// The nearest one: a finger is as big as two lines, and it counts even
    /// past the end of a line.
    func word(at point: CGPoint) -> Range<String.Index>? {
        func distance(_ frame: CGRect) -> CGFloat {
            max(frame.minY - point.y, point.y - frame.maxY, 0) * 4 + max(frame.minX - point.x, point.x - frame.maxX, 0)
        }
        return sentences.flatMap(\.pieces).min { distance($0.frame) < distance($1.frame) }?.word
    }
}
