import OddlingsCore
import XCTest

/// Review 2, R2-2 (D-210, D-212): Auch nach Mission 1 wird nur auf Bauinseln gebaut,
/// mit echtem Tippen. Vorher war in Mission 2 jede Zelle mit Abstand zum Weg Bauland.
final class RegionIslandsE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testMissionTwoBuildsOnlyOnIslands() throws {
        let e2e = try E2EApp(["--play", "--e2e-knoten", "m2", "--e2e-erste-welle", E2EApp.wavesOnHold],
                             mission: "mission-02")
        e2e.waitForBoard()
        // Wiese links unten zwischen Weg und Inseln: weit genug vom Weg, dass sie früher
        // Bauland war, und frei von Kopfleiste und Fähigkeitsknopf.
        let meadow = Cell(x: 3, y: 7)
        XCTAssertFalse(e2e.map.buildableCells.contains(meadow), "Wiese ist keine Insel")
        e2e.tap(meadow)
        XCTAssertFalse(e2e.build(.watch).waitForExistence(timeout: 2), "auf der Wiese öffnet kein Baumenü")

        let island = try XCTUnwrap(e2e.map.buildableCells.first)
        e2e.tap(island)
        XCTAssertTrue(e2e.build(.watch).waitForExistence(timeout: 5), "auf der Insel öffnet das Baumenü")
        e2e.screenshot("r2-2-mission-2-insel", in: self)
    }
}
