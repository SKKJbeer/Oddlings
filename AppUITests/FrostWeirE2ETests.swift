import OddlingsCore
import XCTest

/// Mission 2-3 „Frostwehr“ (R2-B Teil 3, D-382 bis D-389): Auf der Klippe nennt die Tafel die
/// Klippe als Grund der größeren Reichweite, vor und nach dem Bau.
final class FrostWeirE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testTowerOnTheCliffNamesTheCliffOnItsSheet() throws {
        let e2e = try E2EApp(["--play", "--e2e-knoten", "2-3", "--e2e-erste-welle", E2EApp.wavesOnHold,
                              "--e2e-ohne-hinweise"],
                             mission: "mission-2-3")
        e2e.waitForBoard()
        let cliff = try XCTUnwrap(e2e.map.buildableCells.first { e2e.map.isCliff($0) }, "2-3 hat eine Klippe")
        let range = e2e.app.descendants(matching: .any)["stat.range"]

        e2e.tap(cliff)
        let watch = e2e.build(.watch)
        XCTAssertTrue(watch.waitForExistence(timeout: 5), "Baumenü öffnet")
        watch.tap()
        XCTAssertTrue(range.waitForExistence(timeout: 5), "Vorschau zeigt die Reichweite")
        XCTAssertTrue(range.label.hasPrefix("Reichweite · Klippe"), "Vorschau: \(range.label)")
        e2e.screenshot("r2-b-klippe-vorschau", in: self)
        watch.tap()
        XCTAssertTrue(watch.waitForNonExistence(timeout: 5), "Menü schließt nach dem Bau")

        e2e.tap(cliff)
        XCTAssertTrue(range.waitForExistence(timeout: 5), "Tafel des gebauten Turms")
        XCTAssertTrue(range.label.hasPrefix("Reichweite · Klippe"), "Tafel: \(range.label)")
    }
}
