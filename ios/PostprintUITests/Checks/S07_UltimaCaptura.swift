//
//  S07_UltimaCaptura.swift
//
//  «Clean the last screenshot», as when the Control Center button calls it: with
//  the app closed, with it open on another screen, twice, and with nothing to clean.
//

import XCTest

final class S07_UltimaCaptura: SandboxCase {
    func test1_closedAndTwice() throws {
        covers("22", "25")
        try open(away: "clean", orders: ["ACCESS": "all", "ERRAND": "clean"])
        try waitForPost(Pretend.short.text, within: 60)
        let first = try now().world
        check("22", "With the app closed: it opens with the last screenshot, clean", first.posts.first?.says(Pretend.short) == true && first.postCount == 1, first.posts.first?.summary ?? "")
        // Newer than the screenshot, but from the camera.
        check("22", "A newer photo from the camera isn't touched", first.opened["paisaje"] == nil)
        snap("22", "clean")
        try backToWall()
        try leaveAndComeBack()
        try waitForPost(Pretend.short.text)
        let second = try now().world
        check("25", "The second time, the post that was there opens", second.postCount == 1, "\(second.postCount) on the wall")
        check("25", "… and the screenshot isn't even read again", second.opened["corto"] == first.opened["corto"], "\(second.opened["corto"] ?? 0)")
    }

    func test2_withSomethingOpen() throws {
        covers("22")
        try open(startOver: "wall", away: "clean", orders: ["ACCESS": "all"])
        try waitForPost()
        try backToWall()
        try openSettings()
        try leaveAndComeBack()
        // On that wall the post is already there, but nobody knows which screenshot it was.
        try waitForPost(Pretend.short.text, within: 60)
        check("22", "With Settings open, it closes them and cleans it", !app.staticTexts[t("Font")].exists)
        check("22", "… without repeating the post", try now().world.postCount == Pretend.wall.count)
    }

    func test3_nothingToClean() throws {
        covers("22")
        try open(startOver: "nothing", orders: ["ACCESS": "all", "ERRAND": "clean"])
        check("22", "Without screenshots, it says so", sees(t("There are no screenshots yet."), within: 10))
        snap("22", "none")
        try open(orders: ["ACCESS": "none", "ERRAND": "clean"])
        check("22", "Without access to Photos, it says how to give it", sees(t("To clean the last screenshot, give the app access to Photos in the iPhone's Settings."), within: 10))
        snap("22", "no-access")
    }
}
