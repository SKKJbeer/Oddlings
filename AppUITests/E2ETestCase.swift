import XCTest

/// Gemeinsame Grundlage aller End-zu-End-Fälle (D-512). Neue Klassen erben von
/// hier, nicht von `XCTestCase`; `scripts/regeln-pruefen.sh` prüft das.
///
/// Warum eine Grundlage: Bis 0.85 blieb die App nach jedem Test stehen, oft mitten
/// in einer Mission bei 40-fachem Zeitraffer. Der nächste Test drehte das Gerät,
/// wartete auf Ruhe in dieser ausgelasteten App und musste sie danach selbst
/// beenden. Auf den Läufern unter iOS 27 scheiterte genau das zufällig mit
/// „Failed to terminate“, „Failed to launch“ oder einer Zeitüberschreitung beim
/// Abfragen, jedes Mal in einem anderen Test (CI 06. bis 09.12.2026).
class E2ETestCase: XCTestCase {
    /// Großzügig, weil der Simulator im Shard unter Last steht; im Normalfall
    /// kehrt jede Wartebedingung sofort zurück.
    static let patience: TimeInterval = 15

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    override func tearDown() {
        // XCTest ruft tearDown auf dem Hauptfaden.
        MainActor.assumeIsolated { E2EApp.shutDown(XCUIApplication()) }
        super.tearDown()
    }

    /// Tippt erst, wenn das Element da, sichtbar und bedienbar ist. Ein Tippen
    /// während einer Einblendung geht auf langsamen Läufern sonst ins Leere
    /// (main c436f18: Stufe blieb bei I).
    @MainActor
    func tapWhenReady(_ element: XCUIElement, timeout: TimeInterval = patience,
                      file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "\(element.identifier) erscheint",
                      file: file, line: line)
        let ready = expectation(for: NSPredicate(format: "isHittable == true AND isEnabled == true"),
                                evaluatedWith: element)
        wait(for: [ready], timeout: timeout)
        element.tap()
    }
}
