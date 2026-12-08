import OddlingsCore
import XCTest
@testable import Oddlings

/// Wertetafel am Turm in der Bedienung (D-130): was die Tafel zeigt, wie die
/// Zahlen geschrieben sind und dass Vorschau und Kauf dieselben Werte haben.
/// Werte aus `mission-03.json`, damit eine Balanceänderung keinen Test bricht.
@MainActor
final class TowerStatsTests: XCTestCase {
    private lazy var config: BalanceConfig = {
        var copy = try! BalanceConfig.bundledMission(named: "mission-03")
        copy.mission.startGold = 1_000
        copy.mission.firstWaveDelay = 600
        return copy
    }()
    private lazy var model = BattleModel(config: config, seed: 1, autoplay: false)
    private lazy var controller = BattleController(model: model, interactive: true)

    private func stepAndRefresh() { controller.afterFrame(events: model.step()) }

    private func build(_ kind: TowerKind) throws -> Tower {
        let cell = try XCTUnwrap(model.sim.map.buildableCells.first)
        controller.tap(cell)
        controller.choose(kind)
        controller.choose(kind)
        stepAndRefresh()
        controller.tap(cell)
        return try XCTUnwrap(model.state.towers.last)
    }

    func testTowerShowsItsValuesUntilUpgradeIsArmed() throws {
        let tower = try build(.watch)
        let now = controller.statChanges(for: tower)
        XCTAssertEqual(now.map(\.figure), [.damagePerSecond, .damage, .rate, .range])
        XCTAssertTrue(now.allSatisfy(\.isUnchanged), "ohne Vorschau kein Vergleich")

        controller.upgrade()
        let preview = controller.statChanges(for: try XCTUnwrap(controller.selectedTower))
        let second = TowerSheet(kind: .watch, stats: try XCTUnwrap(config.stats(of: .watch, level: 2)))
        XCTAssertEqual(preview.map(\.after), second.readings.map(\.value), "Vorschau = Werte nach dem Kauf")
        XCTAssertFalse(preview[0].isUnchanged)

        controller.upgrade()
        stepAndRefresh()
        let bought = controller.statChanges(for: try XCTUnwrap(controller.selectedTower))
        XCTAssertEqual(bought.map(\.after), preview.map(\.after), "gekauft wird, was die Tafel versprach")
    }

    func testBuildPreviewHasValuesBankHasNone() {
        XCTAssertEqual(controller.statChanges(for: .lightning).first?.figure, .damagePerSecond)
        XCTAssertTrue(controller.statChanges(for: .bank).isEmpty)
    }

    /// Anhöhe (D-231): Vorschau, Tafel und Kreis rechnen den Faktor der Zelle, und
    /// die Kachel der Reichweite nennt den Grund.
    func testHeightLiftsRangeOnTheSheet() throws {
        var lifted = config
        var zones = try XCTUnwrap(lifted.map.zones)
        let cell = zones[0].cells[0]
        zones[0] = BuildZone(id: zones[0].id, kind: .height, rects: [CellRect(x: cell.x, y: cell.y, width: 1, height: 1)])
        lifted.map.zones = zones
        lifted.terrain = TerrainConfig(height: .init(rangeFactor: 1.2, maxCells: 2))
        let model = BattleModel(config: lifted, seed: 1, autoplay: false)
        let controller = BattleController(model: model, interactive: true)
        let base = try XCTUnwrap(lifted.towers[.watch]).range

        XCTAssertEqual(controller.terrainName(cell), "Anhöhe")
        let preview = controller.statChanges(for: .watch, at: cell).first { $0.figure == .range }
        XCTAssertEqual(try XCTUnwrap(preview?.after), base * 1.2, accuracy: 1e-9)
        controller.tap(cell)
        controller.choose(.watch)
        XCTAssertEqual(try XCTUnwrap(controller.previewRange).range, base * 1.2, accuracy: 1e-9, "Kreis = Tafel")
        controller.choose(.watch)
        controller.afterFrame(events: model.step())
        let tower = try XCTUnwrap(model.state.towers.last)
        let built = controller.statChanges(for: tower).first { $0.figure == .range }
        XCTAssertEqual(try XCTUnwrap(built?.after), base * 1.2, accuracy: 1e-9, "gebaut wird, was die Vorschau zeigte")
        XCTAssertEqual(TowerStatTexts.label(.range, kind: .watch, terrain: "Anhöhe"), "Reichweite · Anhöhe")
        XCTAssertEqual(TowerStatTexts.label(.damage, kind: .watch, terrain: "Anhöhe"), "Schaden", "nur die Reichweite nennt den Grund")
    }

    /// Klippe (D-386): Die Tafel nennt die Klippe als Grund der Reichweite, nicht die Anhöhe.
    func testCliffNamesItselfOnTheSheet() throws {
        var lifted = config
        var zones = try XCTUnwrap(lifted.map.zones)
        let cell = zones[0].cells[0]
        zones[0] = BuildZone(id: zones[0].id, kind: .cliff, rects: [CellRect(x: cell.x, y: cell.y, width: 1, height: 1)])
        lifted.map.zones = zones
        lifted.terrain = TerrainConfig(cliff: .init(rangeFactor: 1.2, airRangeFactor: 1.56, maxCells: 2))
        let controller = BattleController(model: BattleModel(config: lifted, seed: 1, autoplay: false), interactive: true)
        XCTAssertEqual(controller.terrainName(cell), "Klippe")
        let base = try XCTUnwrap(lifted.towers[.watch]).range
        let preview = controller.statChanges(for: .watch, at: cell).first { $0.figure == .range }
        XCTAssertEqual(try XCTUnwrap(preview?.after), base * 1.2, accuracy: 1e-9)
        XCTAssertNil(controller.terrainName(zones[1].cells[0]), "flaches Bauland nennt nichts")
    }

    func testTallyCountsSecondsSinceBuilding() throws {
        let tower = try build(.watch)
        for _ in 0..<(config.simulation.ticksPerSecond * 3) { stepAndRefresh() }
        XCTAssertEqual(controller.secondsInBattle(try XCTUnwrap(controller.selectedTower)), 3)
        XCTAssertTrue(TowerStatTexts.tally(tower, seconds: 75).hasSuffix("seit 1:15"))
    }

    func testNumbersAreWrittenInGerman() {
        XCTAssertEqual(TowerStatTexts.value(.damagePerSecond, 22.5), "22,5")
        XCTAssertEqual(TowerStatTexts.value(.damagePerSecond, 151.2), "151")
        XCTAssertEqual(TowerStatTexts.value(.rate, 1.25), "1,25/s")
        XCTAssertEqual(TowerStatTexts.value(.slow, 0.6), "60 %")
        XCTAssertEqual(TowerStatTexts.value(.vulnerable, 0.4), "+40 %")
        XCTAssertEqual(TowerStatTexts.grouped(1_240), "1.240")
        XCTAssertEqual(TowerStatTexts.grouped(1_234_567), "1.234.567")
    }

    func testDeltaChips() {
        func change(_ figure: TowerFigure, _ before: Double?, _ after: Double) -> TowerChange {
            TowerChange(figure: figure, before: before, after: after)
        }
        XCTAssertEqual(TowerStatTexts.delta(change(.damagePerSecond, 15, 22.5)), "+50 %")
        XCTAssertEqual(TowerStatTexts.delta(change(.damage, 12, 18)), "+6")
        XCTAssertEqual(TowerStatTexts.delta(change(.rate, 1.25, 1.25 / 1.5)), "−33 %", "ein Preis mit echtem Minus")
        XCTAssertEqual(TowerStatTexts.delta(change(.slow, 0.5, 0.6)), "+10")
        XCTAssertEqual(TowerStatTexts.delta(change(.targets, 1, 2)), "+1")
        XCTAssertEqual(TowerStatTexts.delta(change(.range, 2.5, 2.5)), TowerStatTexts.same)
        XCTAssertNil(TowerStatTexts.delta(change(.range, nil, 2.5)))
    }

    func testVoiceOverReadsTheComparison() {
        let change = TowerChange(figure: .damage, before: 12, after: 18)
        XCTAssertEqual(TowerStatTexts.spoken(change, kind: .watch, comparing: true), "Schaden: 12 auf 18, +6")
        XCTAssertEqual(TowerStatTexts.spoken(change, kind: .watch, comparing: false), "Schaden: 18")
    }
}
