//
//  S04_LeerBien.swift
//
//  Every kind of screenshot, added with «+»: the words, the author and the
//  photo, and nothing of what's around them. And the ones that were already there.
//

import XCTest

final class S04_LeerBien: SandboxCase {
    /// Adds one, and compares what was saved with what was drawn.
    private func read(_ id: String, _ capture: Pretend.Capture) throws {
        try add(capture)
        guard let post = try now(until: { $0.world.posts.first?.handle == capture.handle }).world.posts.first else { throw lost("There's no post on the wall") }
        check(id, "«\(capture.id)»: the words and the author, and nothing else", post.says(capture), post.summary)
        check(id, "«\(capture.id)»: \(capture.hasPhoto ? "with its photo" : "without a photo")", post.hasPhoto == capture.hasPhoto)
        check(id, "«\(capture.id)»: \(capture.badge.map { "with its badge, \($0)" } ?? "without a badge")", post.badge == capture.badge, post.badge ?? "none")
        rest(0.5)
        snap(id, capture.id)
        try backToWall()
    }

    func test1_shortLongAndPhotos() throws {
        covers("5", "5.1", "5.2", "5.3", "5.4")
        try open()
        try waitForWall()
        try read("5.1", Pretend.short)
        try read("5.2", Pretend.long)
        try read("5.3", Pretend.photo)
        try read("5.4", Pretend.several)
        check("5", "The four of them are on the wall", try now().world.postCount == 4)
        snap("5", "wall-1")
    }

    func test2_onlyPhotosAndHours() throws {
        covers("5", "5.5", "5.7")
        try open()
        try waitForWall()
        try read("5.5", Pretend.onlyPhotoA)
        try read("5.5", Pretend.onlyPhotoB)
        check("5.5", "Two of only a photo, by the same author, both stay", try now().world.postCount == 2)
        try read("5.7", Pretend.hours)
        check("5", "The three of them are on the wall", try now().world.postCount == 3)
        snap("5", "wall-2")
    }

    func test3_emojiAndQuoted() throws {
        covers("5.6", "5.8")
        try open()
        try waitForWall()
        try read("5.6", Pretend.emoji)
        try add(Pretend.quoting)
        let quoting = try now().world.posts.first
        check("5.8", "The author's words come out, without the quoted post", quoting?.says(Pretend.quoting) == true, quoting?.summary ?? "nothing")
        snap("5.8", "quoted")
    }

    func test4_verifiedDarkTimelineAndLanguages() throws {
        covers("5", "5.9", "5.10", "5.11", "5.12")
        try open()
        try waitForWall()
        try read("5.9", Pretend.verified)
        try read("5.10", Pretend.dark)
        try read("5.11", Pretend.timeline)
        try read("5.12", Pretend.german)
        try read("5.12", Pretend.japanese)
        check("5", "The five of them are on the wall", try now().world.postCount == 5)
        snap("5", "wall-3")
    }

    /// The badge of a verified account, in the three styles, and what takes it away.
    func test8_badges() throws {
        covers("50")
        // X's blue.
        func blue() -> Int { dots(of: [29, 155, 240]) }
        try open(look: .light)
        try waitForWall()
        try add(Pretend.short)
        rest(0.5)
        check("50", "One that isn't verified has none", blue() < 40, "\(blue()) blue dots")
        try backToWall()
        for (capture, name) in [(Pretend.timeline, "gold"), (Pretend.dark, "gray"), (Pretend.verified, "blue")] {
            try add(capture)
            rest(0.5)
            let badge = try now().world.posts.first?.badge
            check("50", "The \(name) one is read", badge == capture.badge, badge ?? "none")
            snap("50", "\(name)-classic")
            if capture.id != Pretend.verified.id { try backToWall() }
        }
        for style in ["classic", "poster", "mono"] {
            if style != "classic" { try swipeStyle() }
            check("50", "It can be seen in \(style)", blue() > 250, "\(blue()) blue dots")
            snap("50", "blue-\(style)")
        }
        try swipeStyle(forward: false)
        try swipeStyle(forward: false)
        // With another name, it's nobody's.
        try tap(shown() ?? app, "the image")
        try need(app.keyboards.firstMatch, "the keyboard")
        let name = app.textFields.firstMatch
        try type("Otra 2026", in: name, "the name")
        try tap(app.buttons[t("Done")].firstMatch, "«Listo»")
        try waitForPost(Pretend.verified.text)
        rest(0.5)
        let changed = try now(within: 4) { $0.world.posts.first?.name == "Otra 2026" }.world.posts.first
        check("50", "With another name, the badge goes", changed?.name == "Otra 2026" && changed?.badge == nil && blue() < 40, "\(changed?.name ?? ""): \(changed?.badge ?? "none"), \(blue()) blue dots")
        snap("50", "another-name")
        try backToWall()
        snap("50", "wall")
    }

    func test7_asXIsToday() throws {
        covers("5", "5.13", "5.14")
        try open()
        try waitForWall()
        try read("5.13", Pretend.foreign)
        try read("5.14", Pretend.tall)
        check("5", "The two of them are on the wall", try now().world.postCount == 2)
        snap("5", "wall-4")
    }

    func test9_betweenQuotes() throws {
        covers("5.15")
        try open(orders: ["LAST": "cita"])
        try waitForWall()
        try read("5.15", Pretend.quotation)
    }

    func test10_lowLinesAndNumbers() throws {
        covers("5.16")
        for capture in [Pretend.lowLine, Pretend.mention] {
            try open(orders: ["LAST": capture.id])
            try waitForWall()
            try read("5.16", capture)
            app.terminate()
        }
    }

    func test5_oneThatWasThere() throws {
        covers("6")
        try open()
        try waitForWall()
        try add(Pretend.short)
        try backToWall()
        try add(Pretend.photo)
        try backToWall()
        // Another screenshot of the same post.
        try choose("corto-otra-vez")
        try waitForPost(Pretend.short.text, within: 40)
        let after = try now().world
        check("6", "The same post isn't added twice", after.postCount == 2, "\(after.postCount) on the wall")
        check("6", "The one from before opens, and is now the first", after.posts.first?.says(Pretend.short) == true, after.posts.first?.summary ?? "")
    }

    func test6_corrected() throws {
        covers("7")
        try open()
        try waitForWall()
        try add(Pretend.short)
        guard let image = shown() else { throw lost("The post isn't on screen") }
        try tap(image, "the image")
        try need(app.keyboards.firstMatch, "the keyboard")
        snap("7", "correcting")
        // A number, so that the keyboard doesn't correct it.
        app.typeText(" 2026")
        try tap(app.buttons[t("Done")].firstMatch, "«Listo»")
        // At once: by itself iOS takes 15 seconds, and the app may close before.
        let fixed = try now(within: 4) { $0.world.posts.first?.text.contains("2026") == true }.world.posts.first?.text ?? ""
        check("7", "What was corrected is saved at once", fixed.contains("2026"), fixed)
        try waitForPost()
        snap("7", "corrected")
        try backToWall()
        try choose(Pretend.short.id)
        try waitForPost(fixed, within: 40)
        let after = try now().world
        check("7", "The same screenshot again: it isn't repeated", after.postCount == 1, "\(after.postCount) on the wall")
        check("7", "… and it keeps the correction", after.posts.first?.text == fixed, after.posts.first?.text ?? "")
    }
}
