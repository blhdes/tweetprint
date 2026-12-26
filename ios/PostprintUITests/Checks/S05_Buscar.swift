//
//  S05_Buscar.swift
//
//  «Find posts in my screenshots», with invented Photos: finding, stopping,
//  choosing, saving, deleting, starting again, iCloud and the permission.
//

import XCTest

final class S05_Buscar: SandboxCase {
    func test1_theWallFillsUp() throws {
        covers("9")
        try open(isSlow: true)
        try waitForWall()
        try startSearch()
        try need(app.buttons["sandbox.access.all"].firstMatch, "the question about Photos")
        rest(0.5)
        snap("9", "permission")
        try answer("sandbox.access.all", "access to Photos")
        let start = Date()
        try need(stopButton, "the search")
        let early = counter()
        let half = time(upTo: 90) { (counter()?.checked ?? 0) >= 12 }
        let middle = counter()
        check("9", "The counter goes up", half != nil && (early?.checked ?? 0) < (middle?.checked ?? 0), "\(early.map { "\($0)" } ?? "-") → \(middle.map { "\($0)" } ?? "-")")
        check("9", "Meanwhile the screen doesn't turn off", try now().world.staysAwake)
        check("9", "The wall fills up by itself", tile(Pretend.short.text).exists)
        snap("9", "halfway")
        try waitForSearchToEnd()
        clip("9", "filling-up", since: max(start, Date().addingTimeInterval(-20)))
        check("9", "It finds the \(Pretend.findable) posts", sees(t("%lld posts in your screenshots", Pretend.findable), within: 3), "it offers to save \(toSave() ?? 0)")
        check("9", "Then the screen can turn off again", try !now(until: { !$0.world.staysAwake }).world.staysAwake)
        check("9", "Nothing is saved until someone says so", try now().world.postCount == 0)
        snap("9", "found")
    }

    func test2_stop() throws {
        covers("10")
        try open(startOver: "many", isSlow: true, orders: ["ACCESS": "all"])
        try waitForWall()
        try startSearch()
        guard time(upTo: 90, until: { (counter()?.checked ?? 0) >= 24 }) != nil, let halfway = counter() else { throw lost("The search doesn't go on") }
        try tap(stopButton, "«Parar»")
        let stopped = time(upTo: 5) { !stopButton.exists }
        check("10", "It stops right away (at \(halfway.checked) of \(halfway.total))", seconds: stopped, under: 1.5)
        let kept = toSave() ?? 0
        rest(4)
        check("10", "It keeps what it had found, and doesn't go on", kept > 0 && toSave() == kept, "\(kept), and 4 seconds later \(toSave() ?? 0)")
        snap("10", "stopped")
    }

    func test3_chooseSaveAndDelete() throws {
        covers("11", "12")
        try open(orders: ["ACCESS": "all"])
        try waitForWall()
        try startSearch()
        try waitForSearchToEnd()
        check("11", "Before saving it doesn't offer to delete anything", !sees(t("Delete %lld screenshots", Pretend.findable)) && toSave() == Pretend.findable, "\(toSave() ?? 0) to save")
        // Two of the first ones, out.
        for capture in [Pretend.short, Pretend.photo] { try tap(tile(capture.text), "«\(capture.id)»") }
        rest(0.5)
        let left = Pretend.findable - 2
        check("11", "The ones that are tapped go out", toSave() == left && !tile(Pretend.short.text).isSelected && tile(Pretend.long.text).isSelected, "\(toSave() ?? 0) to save")
        snap("11", "two-out")
        try tap(t("Save %lld", left))
        let saved = try now { $0.world.postCount == left }.world
        check("11", "Only the others are saved", saved.postCount == left && !saved.posts.contains { $0.says(Pretend.short) || $0.says(Pretend.photo) }, "\(saved.postCount)")
        check("11", "And then it offers to delete the screenshots", sees(t("Delete %lld screenshots", left), within: 4) && saved.deleted.isEmpty)
        snap("11", "saved")

        try tap(t("Delete %lld screenshots", left))
        try answer("sandbox.delete.cancel", "delete?")
        rest(1)
        check("12", "Saying no, nothing is deleted and the question stays", try now().world.deleted.isEmpty && sees(t("Delete %lld screenshots", left)))
        try tap(t("Delete %lld screenshots", left))
        try answer("sandbox.delete.allow", "delete?")
        let after = try now { !$0.world.deleted.isEmpty }.world
        check("12", "Saying yes, the ones that were saved are deleted, and no other", after.deleted.count == left && Set(after.deleted).isDisjoint(with: ["corto", "foto", "corto-otra-vez", "chat", "nota", "ajustes", "mapa", "paisaje"]), after.deleted.joined(separator: ", "))
        try waitForWall()
        check("12", "The posts are still on the wall", try now().world.postCount == left)
    }

    func test4_searchAgain() throws {
        covers("13")
        try open(isSlow: true, orders: ["ACCESS": "all"])
        try waitForWall()
        try startSearch()
        guard time(upTo: 90, until: { (toFind() ?? 0) >= 4 }) != nil else { throw lost("It doesn't find any") }
        try tap(stopButton, "«Parar»")
        _ = time(upTo: 5) { toSave() != nil }
        let first = toSave() ?? 0
        try saveAndKeep(first)

        try startSearch()
        try waitForSearchToEnd()
        let second = toSave() ?? 0
        check("13", "It goes on with the ones that were left", first > 0 && first + second == Pretend.findable, "\(first) and then \(second)")
        try saveAndKeep(second)
        let world = try now().world
        check("13", "None is repeated", world.postCount == Pretend.findable && Set(world.posts.map { $0.handle + $0.text }).count == Pretend.findable - 1, "\(world.postCount) on the wall")

        try startSearch()
        try waitForSearchToEnd()
        check("13", "With nothing left, it says so", sees(t("No new posts in your screenshots"), within: 3))
        snap("13", "nothing-new")
    }

    /// The number in the title.
    private func toFind() -> Int? {
        let title = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", t("%lld posts in your screenshots", 9).replacingOccurrences(of: "9", with: ""))).firstMatch
        return title.exists ? Int(title.label.prefix { $0.isNumber }) : nil
    }

    private func saveAndKeep(_ count: Int) throws {
        try tap(t("Save %lld", count))
        try tap(t("Keep them"))
        try waitForWall()
        rest(0.8)
    }

    func test5_closedHalfway() throws {
        covers("14")
        try open(startOver: "many", orders: ["ACCESS": "all"])
        try waitForWall()
        try startSearch()
        guard time(upTo: 240, until: { (counter()?.checked ?? 0) >= 104 }) != nil, let halfway = counter() else { throw lost("The search doesn't get to a hundred") }
        app.terminate()
        try open(startOver: nil)
        try waitForWall()
        try startSearch()
        try need(stopButton, "the second search")
        let again = counter()
        check("14", "It doesn't start over", again.map { $0.total <= halfway.total - 75 } == true, "\(halfway.checked) of \(halfway.total) before closing, and then \(again?.total ?? 0) to look at")
        snap("14", "again")
        try waitForSearchToEnd(within: 240)
        check("14", "And no post is lost", toSave() == 32, "\(toSave() ?? 0) of 32")
    }

    func test6_iCloud() throws {
        covers("15")
        try open(orders: ["ACCESS": "all"])
        try waitForWall()
        try startSearch()
        try waitForSearchToEnd()
        let more = t("%lld more are only in your iCloud. Look there too", Pretend.inCloud)
        check("15", "It says how many are only in iCloud, and hasn't downloaded them", try now().world.downloaded.isEmpty && sees(more, within: 3))
        snap("15", "icloud")
        try tap(more)
        let after = try now(within: 40) { $0.world.downloaded.count == Pretend.inCloud }.world
        try waitForSearchToEnd()
        check("15", "Tapped, it downloads them and looks at them", after.downloaded.count == Pretend.inCloud && toSave() == Pretend.findable + Pretend.inCloud, "\(after.downloaded.joined(separator: ", ")); \(toSave() ?? 0) to save")
    }

    func test7_noAccess() throws {
        covers("16")
        try open()
        try waitForWall()
        try startSearch()
        try answer("sandbox.access.none", "access to Photos")
        check("16", "Without access, it says so", sees(t("The app can't see your screenshots"), within: 4))
        snap("16", "no-access")
        try tap(t("Open Settings"))
        check("16", "The button asks iOS for Settings", try now(until: { $0.world.settingsAsked > 0 }).world.settingsAsked > 0)
        try tap(t("Not now"))
        try waitForWall()

        try open()
        try waitForWall()
        try startSearch()
        try answer("sandbox.access.some", "access to Photos")
        try waitForSearchToEnd()
        check("16", "With access to some, it says that it only looked at those", sees(t("Only the photos you gave access to were looked at."), within: 4))
        snap("16", "some")
    }
}
