import OddlingsCore
import XCTest

/// Spezialisieren auf dem Sumpfpfad, mit echtem Tippen (P3-1). Preise aus
/// `mission-05a.json`. Geprüft werden Tafel, Knopf und Gold; was SpriteKit
/// zeigt (Turmbild, gemalte Auswahl, A-5), liest der Zähler `scene.art`.
final class SpecializationE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testUpgradeThenSpecializeIntoAVolley() throws {
        let e2e = try E2EApp(["--play", "--e2e-knoten", "m5a", "--e2e-erste-welle", E2EApp.wavesOnHold, "--e2e-fx"],
                             mission: "mission-05a")
        e2e.waitForBoard()
        let start = e2e.config.mission.startGold
        let upgradePrice = try XCTUnwrap(e2e.config.upgradeCost(of: .watch))
        let volleyPrice = try XCTUnwrap(e2e.config.specializations?[.volley]?.cost, "der Sumpfpfad bietet die Salve an")
        let cell = try XCTUnwrap(e2e.map.buildableCells.first)
        e2e.build(.watch, at: cell)
        e2e.waitFor(e2e.gold, toBe: start - e2e.cost(.watch), "Bauen zieht den Preis ab")

        e2e.tap(cell)
        let upgrade = e2e.app.buttons["upgrade"]
        XCTAssertTrue(upgrade.waitForExistence(timeout: 5), "erst aufwerten")
        XCTAssertFalse(e2e.app.buttons["specialize"].exists, "Spezialisieren erst auf Stufe 2")
        upgrade.tap()
        // Erst bestätigen lassen, dann zahlen: Ein zu schnelles zweites Tippen kam einmal
        // nicht an, und das Gold stand still (170 statt 135).
        XCTAssertTrue(e2e.app.staticTexts["upgrade.confirm"].waitForExistence(timeout: 5), "erstes Tippen fragt")
        upgrade.tap()
        let afterUpgrade = start - e2e.cost(.watch) - upgradePrice
        e2e.waitFor(e2e.gold, toBe: afterUpgrade, "Aufwerten zieht den Preis ab")

        let specialize = e2e.app.buttons["specialize"]
        XCTAssertTrue(specialize.waitForExistence(timeout: 5), "auf Stufe 2 steht die Spezialisierung")
        XCTAssertFalse(upgrade.exists, "an der Stelle von Aufwerten")
        specialize.tap()
        XCTAssertTrue(e2e.app.staticTexts["specialize.confirm"].waitForExistence(timeout: 5), "erstes Tippen fragt")
        XCTAssertEqual(e2e.gold, afterUpgrade, "noch nichts bezahlt")
        specialize.tap()
        e2e.waitFor(e2e.gold, toBe: afterUpgrade - volleyPrice, "Spezialisieren zieht den Preis ab")
        XCTAssertEqual(e2e.app.staticTexts["panel.title"].label, "Salve")
        XCTAssertFalse(specialize.exists, "Stufe 3 ist die letzte")
        XCTAssertTrue(e2e.app.buttons["target"].exists, "die Zielwahl bleibt")
        // A-5: Die Salve steht als eigene Gestalt da, die Auswahl ist gemalt.
        let art = e2e.app.staticTexts["scene.art"]
        XCTAssertTrue(art.waitForExistence(timeout: 5), "Bildzähler da")
        let end = Date().addingTimeInterval(5)
        while !art.label.contains("tower_watch_volley"), Date() < end { RunLoop.current.run(until: Date().addingTimeInterval(0.5)) }
        XCTAssertTrue(art.label.contains("towers=tower_watch_volley"), art.label)
        XCTAssertTrue(art.label.contains("selection=gemalt"), art.label)
        e2e.screenshot("p3-1-salve", in: self)
    }

    /// P3-2: In den Ruinen wird der Sporenturm zur Fäulnis.
    @MainActor
    func testRuinsTurnASporeTowerIntoRot() throws {
        let e2e = try E2EApp(["--play", "--e2e-knoten", "m5b", "--e2e-erste-welle", E2EApp.wavesOnHold],
                             mission: "mission-05b")
        e2e.waitForBoard()
        let start = e2e.config.mission.startGold
        let upgradePrice = try XCTUnwrap(e2e.config.upgradeCost(of: .spore))
        let rotPrice = try XCTUnwrap(e2e.config.specializations?[.rot]?.cost, "die Ruinen bieten die Fäulnis an")
        let cell = try XCTUnwrap(e2e.map.buildableCells.first)
        e2e.build(.spore, at: cell)
        e2e.waitFor(e2e.gold, toBe: start - e2e.cost(.spore), "Bauen zieht den Preis ab")

        e2e.tap(cell)
        let upgrade = e2e.app.buttons["upgrade"]
        XCTAssertTrue(upgrade.waitForExistence(timeout: 5), "erst aufwerten")
        upgrade.tap()
        // Erst bestätigen lassen, dann zahlen: Ein zu schnelles zweites Tippen kam einmal
        // nicht an, und das Gold stand still (170 statt 135).
        XCTAssertTrue(e2e.app.staticTexts["upgrade.confirm"].waitForExistence(timeout: 5), "erstes Tippen fragt")
        upgrade.tap()
        let afterUpgrade = start - e2e.cost(.spore) - upgradePrice
        e2e.waitFor(e2e.gold, toBe: afterUpgrade, "Aufwerten zieht den Preis ab")

        let specialize = e2e.app.buttons["specialize"]
        XCTAssertTrue(specialize.waitForExistence(timeout: 5), "auf Stufe 2 steht die Spezialisierung")
        specialize.tap()
        XCTAssertTrue(e2e.app.staticTexts["specialize.confirm"].waitForExistence(timeout: 5), "erstes Tippen fragt")
        specialize.tap()
        e2e.waitFor(e2e.gold, toBe: afterUpgrade - rotPrice, "Spezialisieren zieht den Preis ab")
        XCTAssertEqual(e2e.app.staticTexts["panel.title"].label, "Fäulnis")
        XCTAssertFalse(specialize.exists, "Stufe 3 ist die letzte")
        e2e.screenshot("p3-2-faeulnis", in: self)
    }

    /// P3-3, S15: Ab Mission 6 stehen zwei Sterne zur Wahl. Der andere Stern
    /// wechselt nur die Vorschau, das zweite Tippen auf denselben kauft.
    @MainActor
    func testMissionSixOffersTwoStarsAndBuysTheSecondTappedOne() throws {
        let e2e = try E2EApp(["--play", "--e2e-knoten", "m6a", "--e2e-erste-welle", E2EApp.wavesOnHold],
                             mission: "mission-06a")
        e2e.waitForBoard()
        let start = e2e.config.mission.startGold
        let upgradePrice = try XCTUnwrap(e2e.config.upgradeCost(of: .watch))
        let volleyPrice = try XCTUnwrap(e2e.config.specializations?[.volley]?.cost)
        let cell = try XCTUnwrap(e2e.map.buildableCells.first)
        e2e.build(.watch, at: cell)
        e2e.tap(cell)
        let upgrade = e2e.app.buttons["upgrade"]
        XCTAssertTrue(upgrade.waitForExistence(timeout: 5), "erst aufwerten")
        upgrade.tap()
        // Erst bestätigen lassen, dann zahlen: Ein zu schnelles zweites Tippen kam einmal
        // nicht an, und das Gold stand still (170 statt 135).
        XCTAssertTrue(e2e.app.staticTexts["upgrade.confirm"].waitForExistence(timeout: 5), "erstes Tippen fragt")
        upgrade.tap()
        let afterUpgrade = start - e2e.cost(.watch) - upgradePrice
        e2e.waitFor(e2e.gold, toBe: afterUpgrade, "Aufwerten zieht den Preis ab")

        let volley = e2e.app.buttons["specialize.volley"]
        let falcon = e2e.app.buttons["specialize.falconHold"]
        XCTAssertTrue(volley.waitForExistence(timeout: 5), "Stern für die Salve")
        XCTAssertTrue(falcon.exists, "Stern für den Falkenhorst")
        XCTAssertFalse(upgrade.exists, "kein Aufwerten-Knopf neben den Sternen")
        falcon.tap()
        XCTAssertTrue(e2e.app.staticTexts["specialize.confirm"].waitForExistence(timeout: 5), "erstes Tippen fragt")
        volley.tap()
        XCTAssertEqual(e2e.gold, afterUpgrade, "der andere Stern kauft nicht")
        XCTAssertTrue(e2e.app.staticTexts["specialize.confirm"].exists, "er wechselt nur die Vorschau")
        volley.tap()
        e2e.waitFor(e2e.gold, toBe: afterUpgrade - volleyPrice, "zweites Tippen auf denselben Stern kauft")
        XCTAssertEqual(e2e.app.staticTexts["panel.title"].label, "Salve")
        XCTAssertFalse(volley.exists || falcon.exists, "Stufe 3 ist endgültig")
        e2e.screenshot("p3-3-zwei-sterne", in: self)
    }
}
