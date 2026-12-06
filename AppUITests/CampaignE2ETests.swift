import OddlingsCore
import XCTest

/// Kampagne und Spielstand wie ein Spieler (Konzept r-spielrahmen.md):
/// gewinnen, Sterne auf der Karte sehen, App beenden, Sterne sind noch da.
final class CampaignE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testWinEarnsStarsThatSurviveRelaunch() throws {
        let e2e = try E2EApp(["--e2e-zeitraffer", E2EApp.fastForward, "--e2e-mitspieler"], storage: "sieg", avatar: .elves)
        let resume = e2e.app.buttons["menu.continue"]
        XCTAssertTrue(resume.waitForExistence(timeout: 15), "Menü bietet die nächste Mission an")
        XCTAssertTrue(resume.label.contains("Mission 1"), resume.label)
        resume.tap()
        e2e.waitForBoard()
        XCTAssertTrue(e2e.result.waitForExistence(timeout: 180), "Mission endet")
        XCTAssertEqual(e2e.result.label, "Sieg")
        let lives = try XCTUnwrap(Int(e2e.resultValue("result.lives")))
        let stars = StarRating.stars(outcome: .won, livesLeft: lives, thresholds: e2e.config.mission.stars)
        let earned = "gewonnen, \(stars) von \(StarRating.maximum) Sternen"
        // Helden-Meisterschaft: Sieg plus neu erreichte Sterne geben Funken.
        let heroes = try HeroTable.bundled()
        let reward = e2e.app.descendants(matching: .any).matching(identifier: "result.reward").firstMatch
        XCTAssertTrue(reward.waitForExistence(timeout: 5))
        XCTAssertTrue(reward.label.contains("+\(heroes.winPoints + stars * heroes.newStarPoints) Meisterschaftsfunken"), reward.label)
        let resultStars = e2e.app.descendants(matching: .any).matching(identifier: "result.stars").firstMatch
        XCTAssertEqual(resultStars.label, "\(stars) von \(StarRating.maximum) Sternen")
        let unlocked = heroes.unlocked(stars: stars).filter { $0.unlockStars > 0 }
        let resultHeroes = e2e.app.descendants(matching: .any).matching(identifier: "result.heroes").firstMatch
        if unlocked.isEmpty {
            XCTAssertFalse(resultHeroes.exists)
        } else {
            XCTAssertTrue(resultHeroes.waitForExistence(timeout: 5), "die Siegtafel zeigt die neuen Helden")
            for hero in unlocked {
                XCTAssertTrue(resultHeroes.label.contains(hero.name), "Freischaltung von \(hero.name): \(resultHeroes.label)")
            }
        }

        let next = e2e.app.buttons["result.next"]
        XCTAssertTrue(next.isHittable)
        XCTAssertEqual(next.label, "Weiter zu Mission 2")
        XCTAssertTrue(e2e.app.buttons["result.back"].isHittable)
        XCTAssertTrue(e2e.app.buttons["result.again"].isHittable)
        e2e.screenshot("sieg-mission-1", in: self)
        next.tap()
        XCTAssertTrue(e2e.result.waitForNonExistence(timeout: 5))
        e2e.waitForBoard()
        e2e.app.buttons["hud.back"].tap()
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 5), "die Karte ist aus Mission 2 erreichbar")
        XCTAssertEqual(e2e.app.staticTexts["map.panel.title"].label, "Mission 2")
        XCTAssertEqual(e2e.nodeState("m1"), earned)
        let total = e2e.app.otherElements["map.stars"].label
        XCTAssertTrue(total.hasPrefix("\(stars) von"), total)
        XCTAssertEqual(e2e.nodeState("m2"), "offen", "nach M1 ist Mission 2 spielbar (P2-5)")
        XCTAssertTrue(e2e.mapStart.isEnabled, "Mission 2 hat eine Karte und startet")

        e2e.app.terminate()
        let again = try E2EApp(storage: "sieg", fresh: false)
        let play = again.app.buttons["menu.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 15))
        play.tap()
        XCTAssertTrue(again.mapStart.waitForExistence(timeout: 5))
        XCTAssertEqual(again.nodeState("m1"), earned, "der Sieg ist nach dem Neustart der App noch da")
    }

    @MainActor
    func testLockedMissionsShowWhyAndDoNotStart() throws {
        let e2e = try E2EApp(avatar: .elves)
        let play = e2e.app.buttons["menu.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 15))
        play.tap()
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 5))
        XCTAssertEqual(e2e.nodeState("m1"), "offen")
        XCTAssertTrue(e2e.mapStart.isEnabled)
        XCTAssertEqual(e2e.nodeState("m3"), "gesperrt")
        e2e.node("m3").tap()
        XCTAssertEqual(e2e.app.staticTexts["map.panel.status"].label, "Erst nach Mission 2")
        XCTAssertFalse(e2e.mapStart.isEnabled)
        e2e.node("n1").tap()
        XCTAssertEqual(e2e.app.staticTexts["map.panel.status"].label, "Ab 6 Sternen, du hast 0")
        XCTAssertFalse(e2e.mapStart.isEnabled)
        e2e.node("m7").tap()
        XCTAssertEqual(e2e.app.staticTexts["map.panel.title"].label, "Der Moorkönig")
        XCTAssertEqual(e2e.app.staticTexts["map.panel.status"].label, "Erst nach Sumpfpfad II oder Ruinen II")
    }

    /// A-10 (D-148): Erst nach dem Sieg wählt die Tafel Normal oder Veteran, die
    /// Sterne folgen der Wahl, und „Starten“ öffnet die Mission auf dieser Stufe.
    @MainActor
    func testVeteranStageAppearsAfterWinAndStarts() throws {
        let e2e = try E2EApp(["--e2e-volle-sterne", "m1"], storage: "veteran", avatar: .dwarves)
        let play = e2e.app.buttons["menu.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 15))
        play.tap()
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 5))
        let normal = e2e.app.buttons["map.stage.normal"], veteran = e2e.app.buttons["map.stage.veteran"]
        let stars = e2e.app.descendants(matching: .any)["map.panel.stars"]
        e2e.node("m2").tap()
        XCTAssertFalse(veteran.exists, "vor dem ersten Sieg keine Stufenwahl")
        e2e.node("m1").tap()
        XCTAssertTrue(veteran.waitForExistence(timeout: 5))
        XCTAssertTrue(normal.isSelected, "Normal ist vorgewählt")
        XCTAssertEqual(stars.label, "3 von 3 Sternen")
        veteran.tap()
        XCTAssertTrue(veteran.isSelected)
        XCTAssertEqual(stars.label, "0 von 3 Sternen", "Veteran-Sterne zählen für sich")
        e2e.mapStart.tap()
        e2e.waitForBoard()
    }
}

