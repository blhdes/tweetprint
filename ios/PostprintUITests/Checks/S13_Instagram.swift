//
//  S13_Instagram.swift
//
//  Posts of Instagram: the photo alone when its words are cut, the two
//  screenshots that become one post, and the button to add the words.
//

import XCTest

final class S13_Instagram: SandboxCase {
    private var addCaption: XCUIElement { app.buttons[t("Add the caption")].firstMatch }

    /// Adds one and compares it with what was drawn. Gives back what was saved.
    @discardableResult
    private func read(_ id: String, _ capture: Pretend.Capture) throws -> World.Row {
        try add(capture)
        guard let post = try now(until: { $0.world.posts.first?.handle == capture.handle }).world.posts.first else { throw lost("There's no post on the wall") }
        check(id, "«\(capture.id)»: its words and its user, and nothing else", post.says(capture) && post.isInstagram, post.summary)
        check(id, "«\(capture.id)»: \(capture.hasPhoto ? "with its photo" : "without a photo")", post.hasPhoto == capture.hasPhoto)
        rest(0.5)
        return post
    }

    func test1_thePhotoAlone() throws {
        covers("59", "60")
        try open(startOver: "instagram", look: .light)
        try waitForWall()
        try read("59", Pretend.igPhoto)
        let said = (shown()?.value as? String) ?? ""
        check("59", "The user goes without the «@»", said.hasPrefix(Pretend.igPhoto.handle), said)
        note("59", "The whole photo, and only the user under it", .review, "Look at the picture")
        snap("59", "photo-alone")
        try backToWall()
        try read("60", Pretend.igShort)
        check("60", "It has nothing to add", !addCaption.exists)
        note("60", "The photo first, and its words under it, smaller", .review, "Look at the picture")
        snap("60", "whole")
        try backToWall()
        try read("59", Pretend.igTall)
        snap("59", "tall-photo")
        try backToWall()
        check("59", "The three are on the wall", try now().world.postCount == 3)
        snap("59", "wall")
    }

    func test2_theOtherHalf() throws {
        covers("61", "62")
        for (id, first, second, whole) in [("61", Pretend.igPhoto, Pretend.igWords, Pretend.igWhole), ("62", Pretend.igWords, Pretend.igPhoto, Pretend.igWhole)] {
            try open(startOver: "instagram", look: .light)
            try waitForWall()
            try read(id, first)
            try backToWall()
            try choose(second.id)
            try waitForPost(whole.text, within: 60)
            let after = try now().world
            check(id, "«\(first.id)» and then «\(second.id)»: one post, with everything", after.postCount == 1 && after.posts.first?.says(whole) == true && after.posts.first?.hasPhoto == true, "\(after.postCount): \(after.posts.first?.summary ?? "")")
            rest(0.5)
            snap(id, "joined-\(id)")
            try backToWall()
            // Either of them again.
            for one in [first, second] {
                try choose(one.id)
                try waitForPost(whole.text, within: 60)
                try backToWall()
            }
            check(id, "Captured again, it isn't repeated", try now().world.postCount == 1, "\(try now().world.postCount) on the wall")
            snap(id, "wall-\(id)")
        }
    }

    /// Dark, with several photos, and the photo still on screen with the words opened.
    func test3_dark() throws {
        covers("61", "66")
        try open(startOver: "instagram", look: .dark)
        try waitForWall()
        try read("61", Pretend.igNight)
        try backToWall()
        try choose(Pretend.igNightWords.id)
        try waitForPost(Pretend.igNightWords.text, within: 60)
        let after = try now().world
        check("61", "In dark mode, one post too", after.postCount == 1 && after.posts.first?.says(Pretend.igNightWords) == true && after.posts.first?.hasPhoto == true, "\(after.postCount): \(after.posts.first?.summary ?? "")")
        rest(0.5)
        for style in ["classic", "poster", "mono"] {
            if style != "classic" { try swipeStyle() }
            snap("66", "dark-\(style)")
        }
        note("66", "The three styles in dark", .review, "Look at the pictures")
    }

    func test4_addTheCaption() throws {
        covers("63")
        try open(startOver: "instagram", look: .light)
        try waitForWall()
        try add(Pretend.igTall)
        try need(addCaption, "«Añadir el pie»")
        check("63", "The button can be tapped, and «Frase» isn't there", addCaption.isHittable && !phraseButton.exists)
        snap("63", "button")

        // One that doesn't have the words.
        try pickCaption(Pretend.igPhoto.id)
        let said = app.staticTexts[t("The whole caption isn't in this picture")].firstMatch
        check("63", "With one that doesn't have them, it says so and what to do", said.waitForExistence(timeout: 40) && sees(t("In Instagram, tap “more” and take another screenshot.")))
        snap("63", "not-there")
        try tap(app.buttons[t("OK")].firstMatch, "OK")
        _ = time(upTo: 4) { !said.exists }
        let same = try now().world
        check("63", "… and nothing changes", same.postCount == 1 && same.posts.first?.text.isEmpty == true && addCaption.exists)
        // One of X doesn't have them either.
        try pickCaption(Pretend.short.id)
        check("63", "With one of X, the same", said.waitForExistence(timeout: 40))
        try tap(app.buttons[t("OK")].firstMatch, "OK")
        _ = time(upTo: 4) { !said.exists }

        try pickCaption(Pretend.igTallWords.id)
        let after = try now(within: 40) { $0.world.posts.first?.text.isEmpty == false }.world
        check("63", "With the right one, its words go under the photo", after.postCount == 1 && after.posts.first?.says(Pretend.igTallWords) == true && after.posts.first?.hasPhoto == true, after.posts.first?.summary ?? "")
        try waitForPost(Pretend.igTallWords.text)
        rest(0.6)
        check("63", "… and the button goes away", !addCaption.exists)
        snap("63", "added")
        try backToWall()
        app.terminate()
        try open(startOver: nil, look: .light)
        try openFromWall(Pretend.igTallWords.text)
        check("63", "Closed and opened, it's still there", try now().world.postCount == 1)
        try backToWall()
        try add(Pretend.short)
        check("63", "A post of X has no such button", !addCaption.exists)
    }

    private func pickCaption(_ id: String) throws {
        try tap(addCaption, "«Añadir el pie»")
        let row = app.buttons["sandbox.pick.\(id)"].firstMatch
        try need(row, "the invented screenshots")
        rest(0.6)
        try tap(row, "«\(id)»")
    }

    /// The two screenshots in a row, as they're made: they come in with the app open.
    func test5_waitingOnTheWall() throws {
        covers("64")
        try open(look: .light, away: "captured:\(Pretend.igPhoto.id),\(Pretend.igWords.id)", orders: ["ACCESS": "all", "LAST": "chat"])
        try waitForWall()
        rest(2)
        try leaveAndComeBack()
        // The last one goes first: the words.
        guard time(upTo: 60, until: { waiting.exists && wordsOnly(waiting.value as? String ?? "") == wordsOnly(Pretend.igWords.text) }) != nil else { throw lost("The two of Instagram never waited on the wall") }
        rest(0.8)
        snap("64", "waiting")
        try tap(waiting, "the words")
        check("64", "The first one is cleaned", try now(within: 10) { $0.world.postCount == 1 }.world.postCount == 1)
        guard time(upTo: 40, until: { waiting.exists && (waiting.value as? String ?? "").isEmpty }) != nil else { throw lost("The photo never took its place") }
        rest(0.6)
        snap("64", "the-photo-waits")
        try tap(waiting, "the photo")
        let after = try now(within: 10) { $0.world.posts.first?.hasPhoto == true && $0.world.posts.first?.text.isEmpty == false }.world
        check("64", "The second one is joined to it: one post", after.postCount == 1 && after.posts.first?.says(Pretend.igWhole) == true && after.posts.first?.hasPhoto == true, "\(after.postCount): \(after.posts.first?.summary ?? "")")
        rest(1.5)
        snap("64", "joined")
    }

    func test6_searching() throws {
        covers("65")
        try open(startOver: "instagram", look: .light, orders: ["ACCESS": "all"])
        try waitForWall()
        try startSearch()
        try waitForSearchToEnd()
        check("65", "Seven screenshots of Instagram and one of X are six posts", toSave() == Pretend.igFindable, "\(toSave() ?? 0) to save")
        rest(0.6)
        snap("65", "found")
        try tap(t("Save %lld", Pretend.igFindable))
        let saved = try now { $0.world.postCount == Pretend.igFindable }.world
        check("65", "The two halves are one post, whole", saved.posts.contains { $0.says(Pretend.igWhole) && $0.hasPhoto }, "\(saved.postCount): \(saved.posts.map(\.summary).joined(separator: " / "))")
        check("65", "… and the photo isn't on the wall alone too", saved.posts.count { $0.handle == Pretend.igWhole.handle } == 1)
        // Both screenshots of it, or one would stay in Photos.
        try tap(t("Delete %lld screenshots", Pretend.igFindable + 1))
        try answer("sandbox.delete.allow", "delete?")
        let after = try now { !$0.world.deleted.isEmpty }.world
        check("65", "Deleting takes both of its screenshots", Set(after.deleted).isSuperset(of: [Pretend.igPhoto.id, Pretend.igWords.id]), after.deleted.joined(separator: ", "))
    }

    func test7_stylesAndSharing() throws {
        covers("66", "67")
        try open(startOver: "photos", look: .light)
        try waitForWall()
        snap("66", "wall")
        // The one of X is as always: name and «@».
        try openFromWall(Pretend.photo.text)
        check("66", "One of X keeps its name", (shown()?.value as? String)?.hasPrefix(Pretend.photo.name) == true, shown()?.value as? String ?? "")
        snap("66", "x-as-always")
        try backToWall()
        try openFromWall(Pretend.igNightWords.text)
        for style in ["classic", "poster", "mono"] {
            if style != "classic" { try swipeStyle() }
            snap("66", "light-\(style)")
        }
        note("66", "The photo leads in the three styles, and the one of X hasn't changed", .review, "Look at the pictures")
        try swipeStyle(forward: false)
        try swipeStyle(forward: false)

        try tap(app.buttons[t("Share")].firstMatch, "«Compartir»")
        try need(row(t("Portrait")), "the menu to share")
        rest(0.8)
        snap("67", "menu")
        for (name, size) in [(t("Portrait"), "1080 × 1350"), (t("Square"), "1080 × 1080"), (t("Story"), "1080 × 1920")] {
            let file = try file(of: name, "67")
            check("67", "\(name): \(size), with the user in its name", file.contains(".png · \(size)") && file.contains(Pretend.igNightWords.handle), file)
        }
        let page = try file(of: t("For printing"), "67")
        check("67", "The page to print is one A4", page.contains(".pdf · 1 pages · 595 × 842 pt"), page)
        note("67", "Whole in every size", .review, "Look at the pictures of the files")
    }

    // One walk per look: if one stops, the others don't.
    func test8_largestText() throws {
        covers("68")
        try walk(.largestText)
    }

    func test9_german() throws {
        covers("68")
        try walk(.inLanguage("de"))
    }

    func test10_japanese() throws {
        covers("68")
        try walk(.inLanguage("ja"))
    }

    /// The button, what it says when it can't, and correcting: there's a user and no name.
    private func walk(_ look: Look) throws {
        try open(startOver: "photos", look: look)
        try waitForWall()
        // By its user: another one has only a photo.
        let photo = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", t("Photo"), Pretend.igTall.handle)).firstMatch
        if !photo.isHittable { try reveal(photo, "the one with only a photo") }
        try tap(photo, "the one with only a photo")
        try waitForPost()
        try need(addCaption, "the button to add the words")
        rest(0.5)
        try self.look("68", at: "photo", look)
        check("68", "The button and «Share» don't touch (\(look.name))", addCaption.isHittable && addCaption.frame.maxX < app.buttons[t("Share")].firstMatch.frame.minX, "\(Int(addCaption.frame.maxX)) and \(Int(app.buttons[t("Share")].firstMatch.frame.minX))")
        try pickCaption(Pretend.igPhoto.id)
        try need(app.staticTexts[t("The whole caption isn't in this picture")].firstMatch, "what it says when it can't", within: 40)
        rest(0.5)
        try self.look("68", at: "not-there", look)
        try tap(app.buttons[t("OK")].firstMatch, "OK")
        rest(0.8)
        try tap(shown() ?? app, "the image")
        try need(app.keyboards.firstMatch, "the keyboard")
        rest(0.6)
        check("68", "Correcting, there's only a field for the user (\(look.name))", app.textFields.count == 1, "\(app.textFields.count)")
        try self.look("68", at: "correcting", look)
        note("68", "Everything can be read and nothing is cut off (\(look.name))", .review, "Look at the pictures")
    }
}
