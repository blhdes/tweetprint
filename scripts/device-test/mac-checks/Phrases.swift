import SwiftData
import SwiftUI
import UIKit

/// Keeping one phrase of a long post: what a tap and a finger take, what's shown
/// afterwards, and that the rest of the post is never lost.
@MainActor
enum Phrases {
    static func all(_ store: ModelContext) throws {
        splitting()
        keeping()
        following()
        try showing(store)
        choosing()
    }

    private static func sentences(_ text: String) -> [String] {
        let picker = PhrasePicker(text)
        return picker.sentences.map { String(text[$0]) }
    }

    private static func splitting() {
        let list = PhrasePicker(SandboxWorld.capture("largo").text), points = Array(sentences(list.text).prefix(4))
        MacChecks.check("Each point of a list is a sentence, without its number", points == ["Tres cosas que aprendí ordenando la mesa:", "El cajón de los cables no se ordena, se acepta.", "Todo bolígrafo perdido vuelve en primavera.", "Lo que guardas por si acaso nunca es el caso."], "\(points)")
        let two = list.words.first { list.text[$0] == "2." }.map { String(list.text[list.sentence(with: $0)]) }
        MacChecks.check("… and its number takes it", two == points[2], two ?? "there's no «2.»")
        let hours = sentences(SandboxWorld.capture("horas").text)
        MacChecks.check("The same with a point", hours == ["Mañana en la plaza:", "10:00 Apertura", "11:30 Taller de pan", "18:00 Concierto", "Entrada libre."], "\(hours)")
        let story = "Dice que no se cansa. «¿Y tú?», me pregunta. ¡Ni idea! Son las 10.30 y el Sr. López no ha venido."
        MacChecks.check("The sentences of a text in Spanish", sentences(story) == ["Dice que no se cansa.", "«¿Y tú?», me pregunta.", "¡Ni idea!", "Son las 10.30 y el Sr. López no ha venido."], "\(sentences(story))")
        let japanese = PhrasePicker("彼は「はい」と言った。火曜日のパンはおいしい。")
        let words = japanese.words.map { String(japanese.text[$0]) }
        MacChecks.check("Japanese, that has no spaces, goes by words too", words.count > 5 && words.joined() == japanese.text && words.contains { $0.hasPrefix("「") } && japanese.sentences.count == 2, "\(words)")
        for text in ["", "\n\n", "Hola", "😀", "Sin punto ni nada\ny otra línea", "1. \nHola", "• ", "-", "3."] {
            let picker = PhrasePicker(text)
            MacChecks.check("Nothing odd with \(text.debugDescription)", picker.words.allSatisfy { !$0.isEmpty } && picker.sentences.allSatisfy { !$0.isEmpty }, "\(picker.words.count) words, \(picker.sentences.count) sentences")
        }
    }

    private static func keeping() {
        let picker = PhrasePicker("Dice que eso es dormir poco, que cansarse es otra cosa: es hacer algo que no importa.")
        func words(_ from: String, _ to: String) -> String { picker.phrase(picker.text.range(of: from)!.lowerBound..<picker.text.range(of: to)!.upperBound) ?? "all" }
        MacChecks.check("Cut at a comma, the comma goes", words("dormir", "poco,") == "dormir poco", words("dormir", "poco,"))
        MacChecks.check("… and the one inside stays", words("dormir", "cansarse") == "dormir poco, que cansarse", words("dormir", "cansarse"))
        MacChecks.check("Up to the end, with its full stop", words("es hacer", "importa.") == "es hacer algo que no importa.", words("es hacer", "importa."))
        MacChecks.check("Nor a comma alone", PhrasePicker("Hola , adiós").phrase("Hola , adiós".range(of: ",")!) == nil)
        MacChecks.check("All of it isn't a phrase", words("Dice", "importa.") == "all", words("Dice", "importa."))
    }

    private static func following() {
        let old = "Uno dos. Tres cuatro. Cinco."
        for (what, phrase, new, expected) in [
            ("A letter fixed inside", "Tres cuatro.", "Uno dos. Tres cuatto. Cinco.", "Tres cuatto." as String?),
            ("Something added before", "Tres cuatro.", "Uno y dos. Tres cuatro. Cinco.", "Tres cuatro."),
            ("Something added after", "Tres cuatro.", "Uno dos. Tres cuatro. Cinco y seis.", "Tres cuatro."),
            ("An emoji at the very end", "Cinco.", "Uno dos. Tres cuatro. Cinco. 🥖", "Cinco. 🥖"),
            ("The phrase deleted", "Tres cuatro.", "Uno dos.  Cinco.", nil),
            ("All of it deleted", "Tres cuatro.", "", nil),
            ("From inside it to outside", "Tres cuatro.", "Uno dos. Tres.", "Tres."),
            ("Its last comma stays out", "Tres cuatro", "Uno dos. Tres cuatro, y cinco.", "Tres cuatro"),
            ("Everything replaced", "Tres cuatro.", "Otra cosa.", nil),
        ] {
            let got = PhrasePicker.follow(phrase, from: old, to: new)
            MacChecks.check("\(what): the phrase follows", got == expected, "\(got ?? "nil")")
        }
    }

    private static func showing(_ store: ModelContext) throws {
        let capture = SandboxWorld.capture("largo"), post = Post(capture.reading)
        store.insert(post)
        let phrase = PhrasePicker(post.text).sentences.map { String(post.text[$0]) }.max { $0.count < $1.count } ?? ""
        post.phrase = phrase
        MacChecks.check("Only the phrase is shown", post.content.text == phrase && post.text == capture.text, post.content.text)
        let small = letters(of: capture.reading), big = letters(of: Reading(text: phrase, name: post.name, handle: post.handle))
        MacChecks.check("… with bigger letters", big > small * 1.15, "\(small) → \(big)")
        Shelf.fill(with: [post])
        MacChecks.check("The widget has the phrase", Shelf.tweets().first?.text == phrase, Shelf.tweets().first?.text ?? "nothing")
        MacChecks.check("The search still finds the rest", Search.matches(String(capture.text.prefix(12)), text: post.text, name: post.name, handle: post.handle))
        try store.save()
        let again = try ModelContext(store.container).fetch(FetchDescriptor<Post>()).first
        MacChecks.check("It's saved, and the rest of the post too", again?.phrase == phrase && again?.text == capture.text)
        post.phrase = nil
        MacChecks.check("And the whole post comes back", post.content.text == capture.text)
        for (id, isLong) in [("largo", true), ("corto", false), ("foto", false), ("solofoto-a", false)] {
            // As the app does: with the large text, whichever is chosen.
            let size = letters(of: SandboxWorld.capture(id).reading, .large)
            MacChecks.check("«\(id)» \(isLong ? "is long" : "isn't long")", (size < 20 / 3.9) == isLong, String(format: "%.1f points", size * 3.9))
        }
        store.delete(post)
        try store.save()
    }

    private static func letters(of reading: Reading, _ size: TextSize = .medium) -> CGFloat { PostCanvas(content: PostContent(reading), style: .classic, dark: false, look: Look(size: size)).letterSize ?? .infinity }

    /// The screen itself, as wide as an iPhone 13's: every word in its place, inside
    /// of it, and what a finger takes at each.
    private static func choosing() {
        for id in ["largo", "japones", "horas"] {
            let picker = PhrasePicker(SandboxWorld.capture(id).text), space = CGSize(width: 342, height: 620)
            let place = PhrasePlace(picker, in: space, font: .original), pieces = place.sentences.flatMap(\.pieces)
            let written = pieces.map(\.text).joined().filter { !$0.isWhitespace }, all = picker.text.filter { !$0.isWhitespace }
            MacChecks.check("«\(id)»: no word is missing nor twice", written == all, "\(pieces.count) words at \(place.size) points")
            MacChecks.check("«\(id)»: all of them inside", pieces.allSatisfy { $0.frame.minX > -1 && $0.frame.maxX < space.width + 1 && $0.frame.maxY < space.height + 1 }, "\(pieces.reduce(CGRect.null) { $0.union($1.frame) })")
            MacChecks.check("«\(id)»: a finger on a word takes that word", pieces.allSatisfy { place.word(at: CGPoint(x: $0.frame.midX, y: $0.frame.midY)) == $0.word })
            MacChecks.check("«\(id)»: past the end of the line, the last one", place.word(at: CGPoint(x: 900, y: pieces[0].frame.midY)) == pieces.last { $0.frame.minY == pieces[0].frame.minY }?.word)
        }
    }
}
