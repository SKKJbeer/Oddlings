import OddlingsCore
import XCTest

/// Die App aus Sicht eines Spielers: starten, tippen, ablesen. Alle
/// End-zu-End-Tests gehen über diesen Typ, damit Kennungen und die
/// Lagerechnung der Karte nur an einer Stelle stehen.
///
/// Zahlen (Preise, Startgold, Erstattung) kommen aus der Missionsdatei über
/// OddlingsCore, nie aus dem Test: Eine Balanceänderung bricht keinen
/// Oberflächentest.
@MainActor
struct E2EApp {
    let app = XCUIApplication()
    let config: BalanceConfig
    let sim: Simulation
    var map: MissionMap { sim.map }

    /// Zeitraffer für ganze Missionen. Gleiche feste Schritte, nur mehr je Bild.
    static let fastForward = "40"
    /// Langsamerer Zeitraffer, wenn der Test nach einem Neustart noch ablesen
    /// muss: Bei 40× ist die erste Welle schon da, bevor die Abfrage antwortet,
    /// und die Leben fallen wieder (im ersten Lauf so gesehen).
    static let readableFastForward = "10"

    /// Eine Spielstunde: selbst bei 10× Zeitraffer bleibt die erste Welle
    /// während langsamer Simulator-Eingaben und Accessibility-Snapshots sicher stehen.
    /// Tests können sie weiterhin ausdrücklich über `hud.nextWave` starten.
    static let wavesOnHold = "36000"

    /// Für `--e2e-abklingzeit`: Nach dem Wirken bleibt die Fähigkeit länger
    /// „lädt", als ein Test dauert. Dass sie wiederkommt, prüft
    /// `BattleControllerTests` ohne Uhr.
    static let abilityOnHold = "600"

    /// Jeder Test spielt mit eigenem Spielstand im temporären Ordner, damit ein
    /// Sieg aus einem Test den nächsten nicht verändert. `fresh: false` startet
    /// auf dem Stand, den ein früherer Start mit derselben `storage` schrieb.
    /// `avatar` legt beim Start einen festen Starthelden des Volks an, falls der
    /// Stand noch keinen hat: für Tests, die zur Karte wollen, ohne die Erstwahl zu prüfen.
    /// `mission` nennt die Missionsdatei, aus der Karte und Preise kommen; die
    /// App startet sie mit `--e2e-knoten` (P2-5).
    init(_ arguments: [String] = [], storage: String = "standard", fresh: Bool = true, avatar: Race? = nil,
         mission: String? = nil) throws {
        config = try mission.map { try BalanceConfig.bundledMission(named: $0) } ?? BalanceConfig.missionOne()
        sim = Simulation(config: config)
        // Nur drehen, wenn nötig: Jedes Setzen wartet auf Ruhe in der App.
        if XCUIDevice.shared.orientation != .landscapeLeft { XCUIDevice.shared.orientation = .landscapeLeft }
        app.launchArguments = arguments + ["--e2e-speicher", storage] + (fresh ? ["--e2e-frisch"] : [])
            + (avatar.map { ["--e2e-avatar", $0.rawValue] } ?? [])
        Self.waitUntilGone(app)
        app.launch()
        // Auf ausgelasteten Läufern meldet `launch()` manchmal Erfolg, bevor der
        // Prozess steht; die erste Abfrage scheitert dann mit „does not have a
        // process ID“. Warten kostet im Normalfall nichts.
        _ = app.wait(for: .runningForeground, timeout: 30)
    }

    /// Beendet die App für einen Neustart im selben Test und wartet, bis der
    /// Simulator den Prozess wirklich los ist.
    func quit() {
        app.terminate()
        Self.waitUntilGone(app)
    }

    /// Eine noch laufende Instanz (aus einem Neustart oder dem vorigen Test)
    /// muss weg sein, bevor die nächste startet: Sonst beendet `launch()` sie
    /// selbst und scheitert auf langsamen Läufern mit „Failed to terminate“
    /// (CI Dezember 2026, jedes Mal ein anderer Relaunch-Test).
    static func waitUntilGone(_ app: XCUIApplication) {
        if app.state != .notRunning, !app.wait(for: .notRunning, timeout: 10) {
            app.terminate()
            _ = app.wait(for: .notRunning, timeout: 30)
        }
    }

    /// Am Ende jedes Tests (`E2ETestCase.tearDown`): sofort beenden statt die
    /// laufende Mission bis in den nächsten Test mitzunehmen (D-512).
    static func shutDown(_ app: XCUIApplication) {
        guard app.state != .notRunning else { return }
        app.terminate()
        _ = app.wait(for: .notRunning, timeout: 30)
    }

    // MARK: Elemente

    var board: XCUIElement { app.otherElements["battle.board"] }
    var gold: Int { number(in: app.staticTexts["hud.gold"]) }
    var lives: Int { number(in: app.staticTexts["hud.lives"]) }
    var waveLabel: String { app.staticTexts["hud.wave"].label }
    var nextWave: XCUIElement { app.buttons["hud.nextWave"] }
    var pause: XCUIElement { app.buttons["hud.pause"] }
    var speed: XCUIElement { app.buttons["hud.speed"] }
    var result: XCUIElement { app.staticTexts["result.title"] }
    var pausedHint: XCUIElement { app.staticTexts["hud.paused"] }
    /// Was der Einstieg zeigt (P2-8): `none`, `build` oder `wave`. Nur im Debug-Bau.
    var guideState: XCUIElement { app.staticTexts["guide.state"] }
    func build(_ kind: TowerKind) -> XCUIElement { app.buttons["build.\(kind.rawValue)"] }
    var sell: XCUIElement { app.buttons["sell"] }
    var sellConfirm: XCUIElement { app.staticTexts["sell.confirm"] }
    var pauseCard: XCUIElement { app.otherElements["pause.card"] }
    var resume: XCUIElement { app.buttons["pause.resume"] }
    var restart: XCUIElement { app.buttons["pause.restart"] }
    var giveUp: XCUIElement { app.buttons["pause.quit"] }
    var ability: XCUIElement { app.buttons["ability"] }
    var abilityState: String { ability.value as? String ?? "" }
    var mapView: XCUIElement { app.otherElements["map"] }
    var mapStart: XCUIElement { app.buttons["map.start"] }
    var mapBack: XCUIElement { app.buttons["map.back"] }
    func node(_ id: String) -> XCUIElement { app.buttons["map.node.\(id)"] }
    var worldView: XCUIElement { app.otherElements["world"] }
    var worldBack: XCUIElement { app.buttons["world.back"] }
    func region(_ id: String) -> XCUIElement { app.buttons["world.region.\(id)"] }
    /// Was eine Region zeigt, in Worten (WorldTexts.accessibilityValue).
    func regionState(_ id: String) -> String { region(id).value as? String ?? "" }
    var raceDetail: String { app.staticTexts["map.race.detail"].label }
    var mapAvatar: XCUIElement { app.buttons["map.avatar"] }
    var setup: XCUIElement { app.otherElements["setup"] }
    func setupHero(_ id: HeroID) -> XCUIElement { app.buttons["setup.hero.\(id.rawValue)"] }
    func hero(_ id: HeroID) -> XCUIElement { app.buttons["hero.card.\(id.rawValue)"] }
    func heroSkill(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "hero.skill.\(id)").firstMatch
    }
    var setupConfirm: XCUIElement { app.buttons["setup.confirm"] }
    /// Was ein Knoten zeigt, in Worten (CampaignTexts.accessibilityValue).
    func nodeState(_ id: String) -> String { node(id).value as? String ?? "" }
    /// Wert einer Kachel der Ergebnistafel, z. B. `result.lives`. Vorgelesen
    /// wird immer der echte Wert, auch während die Anzeige noch hochzählt.
    func resultValue(_ id: String) -> String { app.staticTexts[id].label }

    /// Preis aus der Missionsdatei; eine Turmart, die die Mission nicht anbietet,
    /// ist unbezahlbar statt umsonst.
    func cost(_ kind: TowerKind) -> Int { config.cost(of: kind) ?? .max }

    // MARK: Handlungen

    /// „Spielen“, dann auf der Weltkarte in den Flüsterwald (W-1). Wartet, bis
    /// die Knoten nach der Fahrt gelandet sind, damit ein Tippen sie trifft.
    func openRegionOne(file: StaticString = #filePath, line: UInt = #line) {
        let play = app.buttons["menu.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 15), "Startbildschirm", file: file, line: line)
        play.tap()
        XCTAssertTrue(region("r1").waitForExistence(timeout: 5), "Spielen öffnet die Weltkarte", file: file, line: line)
        region("r1").tap()
        XCTAssertTrue(mapStart.waitForExistence(timeout: 8), "der Flüsterwald öffnet die Regionskarte", file: file, line: line)
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
    }

    func waitForBoard(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(board.waitForExistence(timeout: 15), "Karte erscheint", file: file, line: line)
    }

    /// Rand über dem Raster, unter den Schildern der Kopfleiste (D-180): wie
    /// `BattleStyle.boardTop` (Leiste 40 plus zweimal Abstand 6). Die App-Tests
    /// halten den Wert dort fest (`HudLayoutTests.testBoardTopMatchesTheE2ERuler`).
    static let boardTop: CGFloat = 52

    /// Tippt die Mitte einer Zelle.
    func tap(_ cell: Cell) { tap(Point(x: Double(cell.x) + 0.5, y: Double(cell.y) + 0.5)) }

    /// Tippt einen Feldpunkt, etwa eine Stelle am Weg (Steinregen), mit derselben
    /// Rechnung wie BoardLayout: oben der Rand, darunter Seitenverhältnis einpassen, mittig.
    func tap(_ point: Point) {
        let size = board.frame.size
        let free = size.height - Self.boardTop
        let field = min(size.width / CGFloat(map.width), free / CGFloat(map.height))
        let x = (size.width - field * CGFloat(map.width)) / 2 + CGFloat(point.x) * field
        let y = Self.boardTop + (free - field * CGFloat(map.height)) / 2 + CGFloat(point.y) * field
        board.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
    }

    /// Bauen wie ein Spieler: Zelle, Turm (Vorschau), Turm (bauen).
    func build(_ kind: TowerKind, at cell: Cell, file: StaticString = #filePath, line: UInt = #line) {
        tap(cell)
        let button = build(kind)
        XCTAssertTrue(button.waitForExistence(timeout: 5), "Baumenü öffnet", file: file, line: line)
        button.tap()
        // Erst die Vorschau abwarten (D-155): Kam der zweite Tipp, bevor die
        // Tafel stand, zählte er im Simulator manchmal noch als erster.
        XCTAssertTrue(app.staticTexts["panel.title"].waitForExistence(timeout: 5), "Vorschau erscheint", file: file, line: line)
        button.tap()
        XCTAssertTrue(button.waitForNonExistence(timeout: 5), "Menü schließt nach dem Bau", file: file, line: line)
    }

    /// Wartet, bis eine Zahl im HUD den erwarteten Wert hat. Momentaufnahmen
    /// wären unzuverlässig: Die Oberfläche folgt dem Zustand ein Bild später.
    func waitFor(_ value: @autoclosure () -> Int, toBe expected: Int, timeout: TimeInterval = 5,
                 _ message: String, file: StaticString = #filePath, line: UInt = #line) {
        let end = Date().addingTimeInterval(timeout)
        var last = value()
        while last != expected && Date() < end {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
            last = value()
        }
        XCTAssertEqual(last, expected, message, file: file, line: line)
    }

    /// Wartet, bis ein Element genau diese Beschriftung trägt.
    func waitFor(_ element: XCUIElement, label expected: String, timeout: TimeInterval = 5,
                 file: StaticString = #filePath, line: UInt = #line) {
        let end = Date().addingTimeInterval(timeout)
        while element.label != expected && Date() < end {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        XCTAssertEqual(element.label, expected, file: file, line: line)
    }

    /// Bildschirmfoto als Anhang und, wenn die CI einen Ordner nennt
    /// (`ODDLINGS_BILDER`), als Datei zum Vergleich mit dem Entwurf.
    func screenshot(_ name: String, in test: XCTestCase) {
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        test.add(attachment)
        if let folder = ProcessInfo.processInfo.environment["ODDLINGS_BILDER"], !folder.isEmpty {
            let process = ProcessInfo.processInfo
            // Xcode startet für jeden parallelen Worker einen eigenen Simulator.
            // Die Prozesskennung ist der Rückfall, falls die Simulator-ID fehlt.
            let worker = process.environment["SIMULATOR_UDID"] ?? "process-\(process.processIdentifier)"
            let testName = "\(String(describing: type(of: test)))-\(test.name)"
            let safeTestName = String(testName.map { character in
                character.isLetter || character.isNumber || character == "-" || character == "_"
                    ? character : "-"
            })
            let directory = URL(fileURLWithPath: folder, isDirectory: true)
                .appendingPathComponent(worker, isDirectory: true)
                .appendingPathComponent(safeTestName, isDirectory: true)
            let url = directory.appendingPathComponent("\(name).png")
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try? shot.pngRepresentation.write(to: url)
        }
    }

    private func number(in element: XCUIElement) -> Int {
        number(in: element.label)
    }

    private func number(in label: String) -> Int {
        Int(label.split(separator: " ").first ?? "") ?? -1
    }

    /// Leben, Gold und Welle aus einem einzigen Abzug der Oberfläche. Drei
    /// Einzelabfragen brauchen im Zeitraffer so lange, dass zwischen der ersten
    /// und der dritten schon die nächste Welle startet.
    func hudAtOnce() throws -> (lives: Int, gold: Int, wave: String) {
        var labels: [String: String] = [:]
        func collect(_ node: XCUIElementSnapshot) {
            if !node.identifier.isEmpty, labels[node.identifier] == nil { labels[node.identifier] = node.label }
            node.children.forEach(collect)
        }
        collect(try app.snapshot())
        return (number(in: labels["hud.lives"] ?? ""), number(in: labels["hud.gold"] ?? ""), labels["hud.wave"] ?? "")
    }
}
