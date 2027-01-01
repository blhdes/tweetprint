//
//  S11_LetraVozIdiomas.swift
//
//  Every screen with large text, with the largest, in German and in Japanese,
//  and what VoiceOver would say of each post.
//

import XCTest

final class S11_LetraVozIdiomas: SandboxCase {
    // One walk per look and part: if one stops, the others don't.
    func test1_largestText() throws {
        covers("40")
        try walk("40", .largestText)
    }

    func test2_largestTextSearching() throws {
        covers("40")
        try search("40", .largestText)
    }

    func test3_largeText() throws {
        covers("40")
        try walk("40", .largeText)
    }

    func test4_german() throws {
        covers("43")
        try walk("43", .inLanguage("de"))
    }

    func test5_germanSearching() throws {
        covers("43")
        try search("43", .inLanguage("de"))
    }

    func test6_japanese() throws {
        covers("43")
        try walk("43", .inLanguage("ja"))
    }

    func test7_japaneseSearching() throws {
        covers("43")
        try search("43", .inLanguage("ja"))
    }

    private func walk(_ id: String, _ look: Look) throws {
        try open(startOver: "wall", look: look)
        try openFromWall(Pretend.colors.text)
        rest(0.5)
        try self.look(id, at: "post", look)
        try tap(app.buttons[t("Share")].firstMatch, "«Compartir»")
        try need(row(t("Portrait")), "the menu to share")
        rest(0.8)
        try self.look(id, at: "share", look)
        // The last row can be reached, scrolling if it's needed.
        let last = row(t("For printing"))
        if !last.isHittable { try reveal(last, "the last row") }
        check(id, "The whole menu to share can be reached (\(look.name))", last.isHittable)
        try self.look(id, at: "share-end", look)
        try closeShare()
        try backToWall()
        try self.look(id, at: "wall", look)
        try openSettings()
        try self.look(id, at: "settings", look)
        // With the largest text they're halfway: neither at the top nor at the end.
        let largest = app.buttons[t("Large")].firstMatch
        let isBelow = !largest.isHittable
        if isBelow { try reveal(largest, "the sizes of the text") }
        // Before the picture: what iOS looks at after it leaves the sheet back at the top.
        check(id, "The three sizes of the text can be reached (\(look.name))", ["Small", "Medium", "Large"].allSatisfy { app.buttons[t($0)].firstMatch.isHittable })
        if isBelow { try self.look(id, at: "settings-sizes", look) }
        let end = app.buttons.matching(NSPredicate(format: "label == %@", t("Find posts in my screenshots"))).firstMatch
        if !end.isHittable { try reveal(end, "the end of Settings") }
        try self.look(id, at: "settings-end", look)
        try closeSettings()
        try openMenu(of: Pretend.colors.text)
        try self.look(id, at: "menu", look)
        try tap(app.buttons[t("Select several")].firstMatch, "«Seleccionar varios»")
        rest(0.8)
        try tap(t("Share %lld", 1))
        try need(row(t("Carousel")), "the menu for several")
        rest(0.8)
        try self.look(id, at: "share-several", look)
        let widest = [row(t("Carousel"))] + ["No marks", "Dotted line", "Edge marks"].map { app.buttons[t($0)].firstMatch }
        let edge = widest.map(\.frame.maxX).max() ?? 0
        check(id, "The menu for several isn't wider than the screen (\(look.name))", widest.allSatisfy(\.exists) && edge <= screenSize.width - 20, "it ends at \(Int(edge)) of \(Int(screenSize.width))")
        let mark = app.buttons[t("Edge marks")].firstMatch
        if !mark.isHittable {
            try reveal(mark, "the marks for cutting")
            try self.look(id, at: "share-several-end", look)
        }
        note(id, "Everything can be read and nothing is cut off (\(look.name))", .review, "Look at the pictures")
    }

    /// The first screen, the search and what comes after it.
    private func search(_ id: String, _ look: Look) throws {
        try open(look: look)
        try waitForWall()
        rest(2.4)
        try self.look(id, at: "welcome", look)
        check(id, "Both ways to begin can be reached (\(look.name))", plus.isHittable && app.buttons[t("Find posts in my screenshots")].firstMatch.isHittable)
        try startSearch()
        try answer("sandbox.access.all", "access to Photos")
        try waitForSearchToEnd()
        rest(0.8)
        try self.look(id, at: "found", look)
        try tap(t("Save %lld", Pretend.findable))
        try need(app.buttons[t("Keep them")].firstMatch, "the question of deleting")
        rest(0.6)
        try self.look(id, at: "saved", look)
        try tap(t("Keep them"))
        try open(look: look, orders: ["ACCESS": "none"])
        try waitForWall()
        try startSearch()
        try need(app.buttons[t("Not now")].firstMatch, "the screen without access")
        rest(0.4)
        try self.look(id, at: "no-access", look)
        note(id, "Everything can be read and nothing is cut off (\(look.name), searching)", .review, "Look at the pictures")
    }

    func test9_phraseInLargestText() throws {
        covers("40")
        try choosing("40", .largestText)
    }

    func test10_phraseInOtherLanguages() throws {
        covers("43")
        try choosing("43", .inLanguage("de"))
        try choosing("43", .inLanguage("ja"))
    }

    /// A long post, and choosing what to keep of it.
    private func choosing(_ id: String, _ look: Look) throws {
        try open(startOver: "wall", look: look)
        try waitForWall()
        try openLong(Pretend.long.text)
        try self.look(id, at: "long", look)
        try choosePhrase()
        try self.look(id, at: "phrase", look)
        check(id, "Both buttons can be reached (\(look.name))", app.buttons[t("Whole post")].firstMatch.isHittable && app.buttons[t("Done")].firstMatch.isHittable)
        note(id, "Everything can be read and nothing is cut off (\(look.name), a phrase)", .review, "Look at the pictures")
    }

    func test8_whatVoiceOverSays() throws {
        covers("41")
        try open(startOver: "wall")
        try openFromWall(Pretend.colors.text)
        let front = shown()
        check("41", "A post that's open says its words, its author and its style", front.map { wordsOnly($0.label) == wordsOnly(Pretend.colors.text) && $0.value as? String == "Ángela Muñoz, " + t("Classic") } == true, front.map { "\($0.label) — \($0.value ?? "")" } ?? "nothing")
        try swipeStyle()
        check("41", "… and the new one when it changes", (shown()?.value as? String)?.hasSuffix(t("Poster")) == true, shown()?.value as? String ?? "")
        try backToWall()
        let photo = tile(Pretend.photo.text), only = app.buttons[t("Photo")].firstMatch
        check("41", "On the wall: the words, the author and «With a photo»", photo.exists && photo.value as? String == "Otra persona, " + t("With a photo"), "\(photo.label) — \(photo.value ?? "")")
        check("41", "With only a photo it says «Photo»", only.exists && only.value as? String == "Alguien con cámara", only.exists ? "\(only.label) — \(only.value ?? "")" : "nothing")
        let verified = tile(Pretend.verified.text)
        check("41", "Of a verified account, it says so", verified.exists && verified.value as? String == "Ángela Muñoz, " + t("Verified account"), verified.exists ? "\(verified.value ?? "")" : "nothing")
        let nameless = try nameless()
        check("41", "Every button of the wall has a name", nameless.isEmpty, "\(nameless.count) without one")
        try openSettings()
        let unnamed = try self.nameless()
        check("41", "And in Settings", unnamed.isEmpty, "\(unnamed.count) without one")
        audit("41", "What iOS itself finds in Settings", [.sufficientElementDescription, .trait])
    }
}
