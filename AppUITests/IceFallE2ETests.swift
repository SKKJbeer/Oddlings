import OddlingsCore
import XCTest

/// Mission 2-6a „Eisbruch“ (R2-D Teil 3, D-430 bis D-434). Ab Welle 5: Der Zettel nennt Gegner
/// „von Süden“ (zweiter Eingang), nach dem Rufen kündigt er die Lawine an.
final class IceFallE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testForecastNamesSouthThenTheAvalanche() throws {
        let mission = try BalanceConfig.bundledMission(named: "mission-2-6a")
        let wave = try XCTUnwrap(mission.map.avalanche?.wave)
        let e2e = try E2EApp(["--play", "--e2e-knoten", "2-6a", "--e2e-zeitraffer", E2EApp.readableFastForward,
                              "--e2e-erste-welle", E2EApp.wavesOnHold, "--e2e-ohne-hinweise",
                              "--e2e-ab-welle", "\(wave - 1)"],
                             mission: "mission-2-6a")
        e2e.waitForBoard()
        let forecast = e2e.app.descendants(matching: .any)["hud.forecast"]
        let south = expectation(for: NSPredicate(format: "label CONTAINS %@", "von Süden"), evaluatedWith: forecast)
        wait(for: [south], timeout: 30)
        e2e.screenshot("r2-d-eisbruch-sueden", in: self)
        e2e.nextWave.tap()
        let warned = expectation(for: NSPredicate(format: "label CONTAINS %@", "Lawine"), evaluatedWith: forecast)
        wait(for: [warned], timeout: 45)
        e2e.screenshot("r2-d-eisbruch-lawine", in: self)
    }
}
