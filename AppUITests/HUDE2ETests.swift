import XCTest

/// Kopfleiste (WP-13): Anzeige, Welle rufen, Pause, Tempo.
final class HUDE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testHUDShowsStartValues() throws {
        let e2e = try E2EApp(["--play"])
        e2e.waitForBoard()
        XCTAssertEqual(e2e.gold, e2e.config.mission.startGold)
        XCTAssertEqual(e2e.lives, e2e.config.mission.fortressLives)
        XCTAssertEqual(e2e.waveLabel, "Welle 0/\(e2e.config.waves.count)")
        XCTAssertTrue(e2e.nextWave.exists)
        XCTAssertFalse(e2e.app.descendants(matching: .any)["battle.frameMeter"].exists, "Bildrate ist aus, bis man sie einschaltet")
    }

    /// Bildrate (L-1, D-303): eingeschaltet steht unten links, wie flüssig das
    /// Spiel läuft, und die Zahl kommt aus der laufenden Messung.
    @MainActor
    func testFrameMeterShowsLiveFrameRate() throws {
        let e2e = try E2EApp(["--play", "--e2e-bildrate"])
        e2e.waitForBoard()
        let meter = e2e.app.descendants(matching: .any)["battle.frameMeter"]
        XCTAssertTrue(meter.waitForExistence(timeout: 5), "Bildrate unten links")
        e2e.nextWave.tap()
        let measured = NSPredicate(format: "value BEGINSWITH 'fps=' AND NOT (value BEGINSWITH 'fps=0 ')")
        expectation(for: measured, evaluatedWith: meter)
        waitForExpectations(timeout: 10)
    }

    @MainActor
    func testCallNextWaveStartsWaveOne() throws {
        let e2e = try E2EApp(["--play"])
        e2e.waitForBoard()
        e2e.nextWave.tap()
        e2e.waitFor(e2e.app.staticTexts["hud.wave"], label: "Welle 1/\(e2e.config.waves.count)")
    }

    @MainActor
    func testPauseFreezesCountdownAndResumeContinues() throws {
        let e2e = try E2EApp(["--play"])
        e2e.waitForBoard()
        e2e.pause.tap()
        XCTAssertTrue(e2e.pausedHint.waitForExistence(timeout: 5))
        let frozen = e2e.nextWave.label
        RunLoop.current.run(until: Date().addingTimeInterval(2.5))
        XCTAssertEqual(e2e.nextWave.label, frozen, "angehalten läuft der Countdown nicht")

        e2e.pause.tap()
        XCTAssertTrue(e2e.pausedHint.waitForNonExistence(timeout: 5))
        let moved = NSPredicate(format: "label != %@", frozen)
        expectation(for: moved, evaluatedWith: e2e.nextWave)
        // Ein ausgelasteter Simulator braucht nach dem Fortsetzen teils länger als 5 s bis zum nächsten Takt der Anzeige.
        waitForExpectations(timeout: 15)
    }

    @MainActor
    func testSpeedToggles() throws {
        let e2e = try E2EApp(["--play"])
        e2e.waitForBoard()
        XCTAssertEqual(e2e.speed.label, "1×")
        e2e.speed.tap()
        e2e.waitFor(e2e.speed, label: "2×")
        e2e.speed.tap()
        e2e.waitFor(e2e.speed, label: "1×")
    }

    /// Wellenvorschau (A-2, R2, D-159): Unter dem Knopf steht, was Welle 1
    /// bringt, mit den Zahlen der Missionsdatei; nach dem Rufen die nächste.
    @MainActor
    func testForecastNamesTheNextWave() throws {
        // Welle 1 wartet auf den Tipp: Auf einem langsamen Simulator lief der Countdown
        // sonst schon vor dem Tippen ab, und der Tipp rief Welle 2 (PR #162).
        let e2e = try E2EApp(["--play", "--e2e-ohne-hinweise", "--e2e-erste-welle", E2EApp.wavesOnHold])
        e2e.waitForBoard()
        let tag = e2e.app.descendants(matching: .any)["hud.forecast"]
        XCTAssertTrue(tag.waitForExistence(timeout: 5), "Zettel unter dem Wellenknopf")
        let raiders = e2e.config.waves[0].groups.filter { $0.enemy == .raider }.reduce(0) { $0 + $1.count }
        XCTAssertTrue(tag.label.hasPrefix("Welle 1: "), tag.label)
        XCTAssertTrue(tag.label.contains("\(raiders) Plünderer"), tag.label)
        // Konter (T-3, D-451): der Zettel nennt den Turm, der gegen Plünderer stark ist.
        XCTAssertTrue(tag.label.contains("\(raiders) Plünderer (Blitzturm stark)"), tag.label)
        XCTAssertFalse(tag.label.contains("neu"), "in der ersten Welle ist nichts neu: \(tag.label)")
        // Wellenbogen (D-236): Welle 1 ist die Einführung, der Zettel nennt keine Rolle.
        XCTAssertEqual(e2e.config.waves[0].role, .intro)
        XCTAssertFalse(tag.label.contains("Spitze") || tag.label.contains("Finale"), tag.label)

        e2e.nextWave.tap()
        e2e.waitFor(e2e.app.staticTexts["hud.wave"], label: "Welle 1/\(e2e.config.waves.count)")
        let second = NSPredicate(format: "label BEGINSWITH %@", "Welle 2: ")
        expectation(for: second, evaluatedWith: tag)
        waitForExpectations(timeout: 10)
    }

    /// Zwei Eingänge (A-9, D-243): In M6a nennt der Zettel, woher jede Gruppe
    /// kommt; Welle 1 kommt nur von Westen, Welle 4 auch von Süden.
    @MainActor
    func testForecastNamesTheEntranceInMissionSixA() throws {
        let e2e = try E2EApp(["--play", "--e2e-knoten", "m6a", "--e2e-ohne-hinweise", "--e2e-erste-welle", E2EApp.wavesOnHold],
                             mission: "mission-06a")
        e2e.waitForBoard()
        let tag = e2e.app.descendants(matching: .any)["hud.forecast"]
        XCTAssertTrue(tag.waitForExistence(timeout: 5), "Zettel unter dem Wellenknopf")
        XCTAssertTrue(tag.label.hasPrefix("Welle 1: "), tag.label)
        XCTAssertTrue(tag.label.contains("von Westen"), tag.label)
        XCTAssertFalse(tag.label.contains("von Süden"), tag.label)
        let south = try XCTUnwrap(e2e.config.waves.firstIndex { $0.groups.contains { $0.path == 1 } })
        // Zwischen den Wellen läuft eine Pause, die von selbst rufen kann; deshalb
        // nicht jede Nummer erwarten, sondern rufen, bis der Zettel Welle `south + 1` nennt.
        // Der Knopf nimmt ein Tippen nicht in jedem Augenblick an (Lauf 47918509649: ein
        // Tippen blieb ohne Folge); also erneut tippen, bis der Zettel weiterrückt.
        let targetPrefix = "Welle \(south + 1): "
        let deadline = Date().addingTimeInterval(150)
        while !tag.label.hasPrefix(targetPrefix), Date() < deadline {
            let before = tag.label
            if e2e.nextWave.waitForExistence(timeout: 5), e2e.nextWave.isHittable { e2e.nextWave.tap() }
            let moved = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", before), object: tag)
            _ = XCTWaiter().wait(for: [moved], timeout: 10)
        }
        XCTAssertTrue(tag.label.hasPrefix(targetPrefix), tag.label)
        XCTAssertTrue(tag.label.contains("von Süden"), tag.label)
        e2e.screenshot("a-9-zwei-eingaenge", in: self)
    }

    /// Kopfleiste als Schilder (A-5 Teil 2, D-180): Die Karte beginnt oben am
    /// Bildschirm, die Schilder liegen auf ihr, und Bauen trifft weiter die Zelle.
    @MainActor
    func testBoardReachesUnderThePlaques() throws {
        let e2e = try E2EApp(["--play", "--e2e-ohne-hinweise", "--e2e-erste-welle", E2EApp.wavesOnHold])
        e2e.waitForBoard()
        let board = e2e.board.frame
        let window = e2e.app.windows.firstMatch.frame
        XCTAssertEqual(board.minY, window.minY, accuracy: 1, "Karte reicht bis an den oberen Rand")
        for id in ["hud.lives", "hud.gold", "hud.wave", "hud.pause", "hud.speed"] {
            let element = e2e.app.descendants(matching: .any)[id]
            XCTAssertTrue(element.waitForExistence(timeout: 5), id)
            XCTAssertTrue(board.contains(CGPoint(x: element.frame.midX, y: element.frame.midY)), "\(id) liegt auf der Karte")
            XCTAssertLessThanOrEqual(element.frame.maxY, board.minY + E2EApp.boardTop, "\(id) bleibt im Rand über dem Raster")
        }
        let cell = e2e.map.buildableCells[0]
        e2e.build(.watch, at: cell)
        XCTAssertEqual(e2e.gold, e2e.config.mission.startGold - e2e.cost(.watch), "Turm steht auf der gewählten Zelle")
    }
}
