import XCTest

/// Zoom in die Region (W-2, D-570): Die Fahrt hinein und heraus wird im echten Ablauf
/// gemessen. Das Ergebnis steht im Testprotokoll und im CI-Bericht. Eine Grenze für
/// die Bildrate gibt es im Simulator bewusst nicht: Seine Zahlen schwanken mit der
/// Last des Läufers (D-474); gemessen wird am Gerät mit „Bildrate“.
final class WorldFlightE2ETests: E2ETestCase {
    @MainActor
    func testFlightIntoRegionAndBackIsMeasured() throws {
        let e2e = try E2EApp(["--e2e-flugmessung"], avatar: .dwarves)
        tapWhenReady(e2e.app.buttons["menu.play"])
        XCTAssertTrue(e2e.worldView.waitForExistence(timeout: Self.patience), "Spielen öffnet die Weltkarte")
        // Die Weltkarte darf erst ankommen, dann wird gemessen.
        RunLoop.current.run(until: Date().addingTimeInterval(1))

        let stats = e2e.app.staticTexts["world.flight.stats"]
        tapWhenReady(e2e.region("r1"))
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 45), "die Fahrt endet in der Regionskarte")
        let inbound = try waitForMeasurement("hinein", in: stats)
        tapWhenReady(e2e.mapBack)
        XCTAssertTrue(e2e.worldBack.waitForExistence(timeout: 45), "die Fahrt heraus endet auf der Welt")
        let outbound = try waitForMeasurement("heraus", in: stats)

        for (name, line) in [("hinein", inbound), ("heraus", outbound)] {
            // „hinein: 96 Bilder, …“: Der Bildtakt lief über die ganze Fahrt.
            let frames = Int(line.split(separator: " ")[1]) ?? 0
            XCTAssertGreaterThan(frames, 10, "\(name): die Messung hat Bilder gezählt (\(line))")
            print("WELTFLUG \(line)")
            let attachment = XCTAttachment(string: line)
            attachment.name = "weltflug-\(name)"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    /// Wartet, bis die Probe eine Fahrt dieses Namens gemeldet hat, und gibt ihre Zeile zurück.
    @MainActor
    private func waitForMeasurement(_ name: String, in stats: XCUIElement,
                                    file: StaticString = #filePath, line: UInt = #line) throws -> String {
        let done = expectation(for: NSPredicate(format: "label CONTAINS %@", "\(name):"), evaluatedWith: stats)
        wait(for: [done], timeout: Self.patience)
        let part = stats.label.components(separatedBy: " | ").last { $0.hasPrefix("\(name):") }
        return try XCTUnwrap(part, "\(name) gemessen", file: file, line: line)
    }
}
