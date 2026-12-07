import OddlingsCore
import XCTest

/// Weltkarte W-1 (D-355 bis D-359): Spielen führt auf die Welt, der Flüsterwald
/// fliegt in die Regionskarte und zurück, Gesperrtes erklärt sich, und nach dem
/// Moorkönig reißen die Wolken über dem Eisengipfel genau einmal auf.
final class WorldE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testFlyIntoForestAndBackOut() throws {
        // Zeitlupe 30: Der Knopf zum Überspringen lebt dann 27 statt 0,9 s. Mit 4 (3,6 s)
        // kam er auf dem langsameren Simulator von Xcode 27 einmal zu spät (Lauf 47820622900),
        // mit 6 (5,4 s) ebenso, als der Simulator für diesen Test 176 s brauchte (Lauf 47911474103):
        // Tippen und Abfrage dauerten dort länger als die ganze Fahrt. Mit 12 (10,8 s) war der
        // Knopf da, aber beim Tippen schon wieder weg (Lauf 47925453087, Test 221 s).
        let e2e = try E2EApp(["--e2e-zeitlupe", "30"], avatar: .dwarves)
        let play = e2e.app.buttons["menu.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 15))
        play.tap()
        XCTAssertTrue(e2e.worldView.waitForExistence(timeout: 5), "Spielen öffnet die Weltkarte")
        let maximum = try CampaignConfig.regionOne().maximumStars
        XCTAssertEqual(e2e.regionState("r1"), "offen, 0 von \(maximum) Sternen")
        XCTAssertEqual(e2e.regionState("r2"), "gesperrt, Nach dem Sieg über den Moorkönig")
        XCTAssertEqual(e2e.regionState("r4"), "gesperrt, Kommt später als Erweiterung")
        // Die Weltkarte zählt alle betretbaren Regionen, die Region nur ihre (D-374).
        XCTAssertEqual(e2e.app.otherElements["world.stars"].label, "0 von \(try CampaignConfig.world().maximumStars) Sternen")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        e2e.screenshot("welt-1-uebersicht", in: self)

        e2e.region("r1").tap()
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 45), "die Fahrt endet in der Regionskarte")
        XCTAssertEqual(e2e.mapBack.label, "Welt")
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
        XCTAssertEqual(e2e.nodeState("m1"), "offen", "die Knoten sind gelandet")
        e2e.mapBack.tap()
        XCTAssertTrue(e2e.worldBack.waitForExistence(timeout: 45), "die Fahrt heraus endet auf der Welt")
        XCTAssertTrue(e2e.region("r1").waitForExistence(timeout: 3))
        // Die Kopfleiste kommt erst nach der Fahrt; jetzt nimmt die Karte wieder eine Wahl an.
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))

        // Ein Tippen während der Fahrt springt ans Ziel (Konzept 3.3).
        e2e.region("r1").tap()
        let skip = e2e.app.descendants(matching: .any)["world.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 8), "während der Fahrt nimmt die Karte ein Tippen an")
        skip.tap()
        // Ohne Überspringen stünde die Regionskarte erst nach 27 s.
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 8), "überspringen öffnet die Regionskarte sofort")
    }

    @MainActor
    func testLockedRegionExplainsItselfAndStaysClosed() throws {
        let e2e = try E2EApp(avatar: .elves)
        let play = e2e.app.buttons["menu.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 15))
        play.tap()
        XCTAssertTrue(e2e.region("r2").waitForExistence(timeout: 5))
        e2e.region("r2").tap()
        let info = e2e.app.otherElements["world.info"]
        XCTAssertTrue(info.waitForExistence(timeout: 3), "eine Tafel nennt, was dort wartet")
        XCTAssertEqual(e2e.app.staticTexts["world.info.title"].label, "Eisengipfel")
        XCTAssertEqual(e2e.app.staticTexts["world.info.status"].label, "Nach dem Sieg über den Moorkönig")
        XCTAssertFalse(e2e.app.buttons["map.start"].exists, "keine Fahrt in eine gesperrte Region")
        XCTAssertFalse(e2e.app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'kaufen'")).firstMatch.exists,
                       "kein Kaufknopf auf der Karte (E13)")
        e2e.screenshot("welt-2-gesperrt", in: self)
        e2e.app.buttons["world.info.close"].tap()
        XCTAssertTrue(info.waitForNonExistence(timeout: 3))
        e2e.worldBack.tap()
        XCTAssertTrue(play.waitForExistence(timeout: 5))
    }

    @MainActor
    func testKingDefeatedRevealsEisengipfelOnce() throws {
        // Zeitlupe 3: Der Titel steht 6,6 s statt 2,2 s, sonst ist er beim Lesen des Labels schon weg.
        let e2e = try E2EApp(["--e2e-volle-sterne", "m7", "--e2e-zeitlupe", "3"], storage: "welt-aufreissen", avatar: .dwarves)
        let play = e2e.app.buttons["menu.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 15))
        play.tap()
        let title = e2e.app.otherElements["world.reveal"]
        XCTAssertTrue(title.waitForExistence(timeout: 15), "die Wolken reißen auf, der Titel steigt")
        XCTAssertEqual(title.label, "Neue Region: Eisengipfel")
        e2e.screenshot("welt-3-aufreissen", in: self)
        let maximum = try CampaignConfig.bundled(named: "region-02").maximumStars
        XCTAssertEqual(e2e.regionState("r2"), "offen, 0 von \(maximum) Sternen", "seit 0.70.0 ist der Eisengipfel spielbar")
        XCTAssertTrue(title.waitForNonExistence(timeout: 15), "der Titel geht wieder")
        XCTAssertEqual(e2e.regionState("r3"), "gesperrt, Nach dem Sieg über den Frostwyrm")
        e2e.app.terminate()

        let again = try E2EApp(storage: "welt-aufreissen", fresh: false)
        let playAgain = again.app.buttons["menu.play"]
        XCTAssertTrue(playAgain.waitForExistence(timeout: 15))
        playAgain.tap()
        XCTAssertTrue(again.region("r2").waitForExistence(timeout: 5))
        XCTAssertFalse(again.app.otherElements["world.reveal"].waitForExistence(timeout: 4), "das Aufreißen läuft nur einmal")
        XCTAssertEqual(again.regionState("r2"), "offen, 0 von \(maximum) Sternen")
    }

    /// R2-B Teil 1 (D-367 bis D-370): Nach dem Moorkönig fliegt man in den Eisengipfel,
    /// die Regionskarte zeigt Region 2 mit dem Passfuß offen und den übrigen Knoten dahinter,
    /// und „Starten“ öffnet die Schlacht mit Kehren am Hang.
    @MainActor
    func testEnterEisengipfelAndStartPassFoot() throws {
        let e2e = try E2EApp(["--e2e-volle-sterne", "m7", "--e2e-erste-welle", E2EApp.wavesOnHold],
                             storage: "eisengipfel", avatar: .dwarves, mission: "mission-2-1")
        let play = e2e.app.buttons["menu.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 15))
        play.tap()
        let title = e2e.app.otherElements["world.reveal"]
        if title.waitForExistence(timeout: 6) { XCTAssertTrue(title.waitForNonExistence(timeout: 8)) }
        XCTAssertTrue(e2e.region("r2").waitForExistence(timeout: 5))
        e2e.region("r2").tap()
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 8), "der Flug endet auf der Karte des Eisengipfels")
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
        XCTAssertEqual(e2e.app.staticTexts["map.region"].label, "Eisengipfel")
        let regionMaximum = try CampaignConfig.bundled(named: "region-02").maximumStars
        XCTAssertEqual(e2e.app.otherElements["map.stars"].label, "0 von \(regionMaximum) Sternen",
                       "der Kopf zählt nur die Sterne der Region (D-374)")
        XCTAssertEqual(e2e.nodeState("2-1"), "offen")
        // Die übrigen Missionen stehen schon auf der Karte (D-369); 2-2 wartet auf den Sieg in 2-1.
        XCTAssertEqual(e2e.nodeState("2-2"), "gesperrt", "2-2 steht auf der Karte und folgt auf 2-1")
        XCTAssertEqual(e2e.app.staticTexts["map.panel.title"].label, "Passfuß", "der nächste offene Knoten ist gewählt")
        e2e.screenshot("eisengipfel-1-karte", in: self)
        e2e.mapStart.tap()
        e2e.waitForBoard()
        XCTAssertTrue(e2e.waveLabel.contains("\(e2e.config.waves.count)"), "zehn Wellen am Passfuß")
        e2e.screenshot("eisengipfel-2-passfuss", in: self)
    }
}
