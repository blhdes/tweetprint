import SwiftData
import SwiftUI

/// The invented screens of Instagram: what's read in each one, in the eight languages, how
/// the two halves of a post are joined, and a wall that Postprint 1.0 saved.
/// With PICTURES=folder it also leaves the screens, to look at them.
@MainActor
enum Instagram {
    static func reading() async throws {
        for (id, capture) in SandboxCapture.instagram {
            try await read(id, capture)
        }
        // A number at the end of a user passed for a letter on the iPhone: «@ejemplo8», «@ejemplos».
        let numbers = "Con @ejemplo8, @ejemplo5 y @ejemplo0.\nTambién estuvo @ejemplo_1, y la foto es de @ejemplos."
        for id in ["ig-pie", "ig-noche-pie"] { try await read("\(id), with numbers", SandboxWorld.capture(id).inLanguage(.spanish, saying: numbers)) }
        let pairs = [("ejemplos", "ejemplo8", true), ("ejemplo8", "ejemplos", false), ("ejemplos", "ejemplo", false), ("ejemplos", "ejempla8", false), ("ejemplos", "ejemplos", false)]
        MacChecks.check("Only the numbers of a mention change", pairs.allSatisfy { InstagramParser.isSame($0.0, but: $0.1) == $0.2 })
        // A post in Japanese is still read as one, whatever the language of Instagram.
        let japanese = "火曜日のパンはいつもよりおいしいです。\nその理由を知っている人は村に一人もいません。"
        let chinese = "村里的面包星期二最好吃。\n没有人知道这是为什么。", korean = "화요일의 빵은 언제나 더 맛있습니다.\n마을 사람 아무도 그 이유를 모릅니다."
        for (language, words) in SandboxInstagram.Language.all where ["es", "ja"].contains(language) {
            for (name, saying) in [("Japanese", japanese), ("Chinese", chinese), ("Korean", korean)] {
                for id in ["ig-pie", "ig-noche-pie"] { try await read("\(id) \(language), in \(name)", SandboxWorld.capture(id).inLanguage(words, saying: saying)) }
            }
        }
        for (language, words) in SandboxInstagram.Language.all where language != "es" {
            for id in ["ig-foto", "ig-pie", "ig-corta", "ig-noche"] { try await read("\(id) \(language)", SandboxWorld.capture(id).inLanguage(words)) }
        }
    }

    private static func read(_ id: String, _ capture: SandboxCapture) async throws {
        guard let page = capture.instagram, let image = CGImage.decode(capture.file()) else { return MacChecks.check("«\(id)» can be opened", false) }
        FrontPage.save(image, id)
        let found: Reading
        do {
            found = try await Capture.read(image).reading
        } catch {
            return MacChecks.check("Reading «\(id)»", false, "\(error)")
        }
        // Only if it's whole on the screen: over the edge it isn't the post's photo.
        let hasPhoto = page.top > 0, isWhole = page.opening == nil
        // In Japanese and Chinese nothing tells a line that's full from one that ends there.
        let words = MacChecks.plain(found.text) == MacChecks.plain(page.words) || page.words.unicodeScalars.contains { $0.value >= 0x3040 && $0.properties.isAlphabetic } && found.text.filter { !$0.isWhitespace } == page.words.filter { !$0.isWhitespace }
        let isFine = found.isInstagram && found.isPost && found.handle == capture.author.handle && found.name.isEmpty && words && (found.photo != nil) == hasPhoto
            && (isWhole || !hasPhoto || id.hasPrefix("ig-faro") || InstagramPair.starts(page.opening ?? "", with: found.opening))
        MacChecks.check("Reading «\(id)»", isFine, "\(found.handle), \(found.photo == nil ? "no photo" : "photo"), «\(found.text.prefix(60))», opening «\(found.opening)»")
        guard let photo = found.photo, hasPhoto else { return }
        let wanted = 402 * page.ratio * 3
        MacChecks.check("… and its photo is whole", photo.width == 1206 && abs(CGFloat(photo.height) - wanted) <= 4, "\(photo.width) × \(photo.height), and it was \(Int(wanted))")
    }

    // MARK: - The two halves

    static func joining() async throws {
        for (first, second) in [("ig-foto", "ig-pie"), ("ig-pie", "ig-foto"), ("ig-noche", "ig-noche-pie"), ("ig-noche-pie", "ig-noche")] {
            let store = try MacChecks.start("instagram")
            for id in [first, second, first] { try await add(id, to: store) }
            let posts = try store.fetch(FetchDescriptor<Post>()), words = SandboxWorld.capture(first.hasSuffix("pie") ? first : second).text
            MacChecks.check("«\(first)» and then «\(second)» are one post", posts.count == 1 && posts.first?.photo != nil && MacChecks.plain(posts.first?.text ?? "") == MacChecks.plain(words), "\(posts.count): \(posts.map { $0.text.prefix(30) })")
            try MacChecks.empty(store)
        }
        // Nothing in the first one says that they're of the same post: that's what the button is for.
        let store = try MacChecks.start("instagram")
        for id in ["ig-faro", "ig-faro-pie"] { try await add(id, to: store) }
        let posts = try store.fetch(FetchDescriptor<Post>())
        MacChecks.check("Without knowing it, they aren't joined", posts.count == 2, "\(posts.count)")
        if let photo = posts.first(where: { $0.photo != nil }), let words = posts.first(where: { $0.photo == nil }) {
            photo.complete(with: words)
            MacChecks.check("… and with the button, they are", photo.photo != nil && MacChecks.plain(photo.text) == MacChecks.plain(SandboxWorld.capture("ig-faro-pie").text), photo.text)
        }
        try MacChecks.empty(store)
    }

    private static func add(_ id: String, to store: ModelContext) async throws {
        let adding = Adding()
        await adding.read(PhotosPickerItem(id: id))
        guard let found = adding.captures.first else { return MacChecks.check("«\(id)» can be added", false, "\(String(describing: adding.problem))") }
        _ = adding.save(found, in: store)
    }

    // MARK: - Among the screenshots

    static func searching() async throws {
        let store = try MacChecks.start("instagram", ["SANDBOX_ACCESS": "all"])
        let search = Rescue()
        await search.start(saved: [])
        // The faro's two, that aren't known to be one, and the other three with the one of X.
        MacChecks.check("The search joins them too", search.found.count == 6, "\(search.found.map { $0.screenshots })")
        try search.save(in: store)
        SandboxWorld.refresh()
        MacChecks.check("… and they're saved", SandboxWorld.report.postCount == 6 && SandboxWorld.report.posts.count { $0.isInstagram } == 5, "\(SandboxWorld.report.postCount)")
        MacChecks.check("The two screenshots of one post can be deleted", Set(search.savedIDs).isSuperset(of: ["ig-foto", "ig-pie"]), "\(search.savedIDs)")
        let again = Rescue()
        await again.start(saved: try store.fetch(FetchDescriptor<Post>()))
        MacChecks.check("Nothing is new in the next one", again.found.isEmpty, "\(again.found.map(\.id))")
        try MacChecks.empty(store)
    }

    // MARK: - Updating

    static func updating() throws {
        let store = try MacChecks.start("before"), there = SandboxWorld.report.posts
        let wanted = SandboxWorld.captures(of: "before")
        let isTheSame = there.count == wanted.count && zip(there, wanted).allSatisfy { $0.text == $1.text && $0.handle == $1.author.handle && $0.hasPhoto == !$1.photos.isEmpty && !$0.isInstagram }
        MacChecks.check("A wall of Postprint 1.0 opens whole", isTheSame, "\(there.count) of \(wanted.count)")
        MacChecks.check("… with each one's style", there.map(\.style) == wanted.indices.map { $0 == 1 ? "poster" : "classic" }, "\(there.map(\.style))")
        try MacChecks.empty(store)
    }
}
