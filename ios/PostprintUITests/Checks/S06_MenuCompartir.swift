//
//  S06_MenuCompartir.swift
//
//  The screen that the share menu opens, called from the test app: cleaning,
//  copying, closing it halfway, and a photo without words. The real menu is tried by hand.
//

import XCTest

final class S06_MenuCompartir: SandboxCase {
    private var copy: XCUIElement { app.buttons[t("Copy")].firstMatch }
    private var done: XCUIElement { app.buttons[t("Done")].firstMatch }

    func test1_cleanCopyAndOpen() throws {
        covers("17", "18")
        try open(startOver: "wall", orders: ["SHARE": Pretend.timeline.id])
        let start = Date()
        try need(copy, "«Copiar»", within: 90)
        note("17", "It comes out clean right there", .pass, String(format: "%.1f s with the animation", Date().timeIntervalSince(start)))
        rest(0.5)
        snap("17", "clean")
        try tap(copy, "«Copiar»")
        check("18", "It says it's copied", sees(t("Copied"), within: 3))
        check("18", "What's in the clipboard is the image", try now(until: { !$0.world.copied.isEmpty }).world.copied == "public.png · 1080 × 1350", try now().world.copied)
        try tap(done, "«Listo»")
        let waiting = try now(until: { $0.world.inbox == 1 }).world
        check("17", "It's saved without asking anything, and waits for the app", waiting.inbox == 1, "\(waiting.inbox)")
        try open(startOver: nil)
        try waitForWall()
        let after = try now().world
        check("18", "Opening the app, it's the first post", after.posts.first?.says(Pretend.timeline) == true && after.postCount == Pretend.wall.count + 1 && after.inbox == 0, after.posts.first?.summary ?? "")
        check("18", "… and the first one on the wall", wordsOnly(onScreen().first ?? "") == wordsOnly(Pretend.timeline.text), onScreen().first ?? "nothing")
        snap("18", "first-post")
    }

    func test2_closedBeforeItEnds() throws {
        covers("17", "19")
        try open(startOver: "wall", look: .light, orders: ["SHARE": Pretend.timeline.id, "READER": "30x9"])
        check("17", "While it's read, the screenshot is there, dimmed", time(upTo: 10) { isWaiting() } != nil)
        check("17", "… and no circle goes round", !app.activityIndicators.firstMatch.exists)
        let slow = t("Getting ready to read. It can take a minute the first time, and after an update.")
        check("17", "When it takes long, it says why", app.staticTexts[slow].waitForExistence(timeout: 15))
        snap("17", "getting-ready")
        check("19", "Halfway, there's nothing to copy yet", !copy.exists)
        app.terminate()
        try open(startOver: nil)
        try waitForPost(Pretend.timeline.text, within: 60)
        let after = try now(until: { $0.world.inbox == 0 }).world
        check("19", "The app finishes reading it, and saves it", after.posts.first?.says(Pretend.timeline) == true && after.postCount == Pretend.wall.count + 1, after.posts.first?.summary ?? "")
        check("19", "It doesn't come in again", after.inbox == 0)
    }

    func test3_sharedWithTheAppOpen() throws {
        covers("19")
        try open(startOver: "wall", away: "share:\(Pretend.timeline.id)")
        try openFromWall(Pretend.colors.text)
        try leaveAndComeBack()
        try waitForPost(Pretend.timeline.text, within: 60)
        check("19", "With the app already open, it also comes in", try now(until: { $0.world.inbox == 0 }).world.postCount == Pretend.wall.count + 1)
    }

    func test4_photoWithoutWords() throws {
        covers("21")
        try open(startOver: "wall", orders: ["SHARE": "paisaje"])
        check("21", "A photo without words: it says so", sees(t("There is no text in this picture."), within: 60))
        snap("21", "no-words")
        try tap(done, "«Listo»")
        check("21", "Nothing is left waiting, and the wall is the same", try now(until: { $0.world.inbox == 0 }).world.inbox == 0 && now().world.postCount == Pretend.wall.count)
    }
}
