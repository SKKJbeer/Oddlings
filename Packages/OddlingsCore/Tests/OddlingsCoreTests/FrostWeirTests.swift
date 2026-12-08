import XCTest
@testable import OddlingsCore
@testable import OddlingsLab

/// R2-B Teil 3 (D-382 bis D-389): Mission 2-3 „Frostwehr“ mit Schneewehe und Klippe.
final class FrostWeirTests: XCTestCase {
    private func mission() throws -> BalanceConfig { try BalanceConfig.bundledMission(named: "mission-2-3") }

    func testMissionLoadsWithSnowdriftAndOneCliff() throws {
        let config = try mission()
        XCTAssertTrue(config.issues().isEmpty, "\(config.issues())")
        XCTAssertEqual(config.map.fortressSkin, "snow")
        XCTAssertEqual(config.map.snowdrifts?.count, 1, "D-385: eine Wehe")
        let cliffs = (config.map.zones ?? []).filter { $0.kind == .cliff }
        XCTAssertEqual(cliffs.count, 1, "D-385: eine Klippe")
        let cells = try XCTUnwrap(cliffs.first?.cells.count)
        XCTAssertLessThanOrEqual(cells, try XCTUnwrap(config.terrain?.cliff?.maxCells))
        XCTAssertNotNil(config.terrain?.snowdrift)
    }

    /// D-383: Die Wehe bremst nur den Bodenweg; die Fluglinie zieht nicht durch sie hindurch.
    func testSnowdriftLiesOnTheGroundPathButNotUnderTheAirLine() throws {
        let config = try mission()
        let map = MissionMap(config: config.map)
        let ground = config.map.path, air = try XCTUnwrap(config.map.airPaths?.first)
        func sample(_ line: [Point]) -> [Point] {
            zip(line, line.dropFirst()).flatMap { a, b in
                (0...100).map { Point(x: a.x + (b.x - a.x) * Double($0) / 100, y: a.y + (b.y - a.y) * Double($0) / 100) }
            }
        }
        XCTAssertTrue(sample(ground).contains { map.isSnowdrift($0) }, "Wehe auf dem Weg")
        XCTAssertFalse(sample(air).contains { map.isSnowdrift($0) }, "Wehe nicht unter der Fluglinie")
    }

    /// D-384: Von der Klippe reicht die Luftabwehr weiter als am Boden.
    func testCliffReachesFurtherIntoTheAir() throws {
        let cliff = try XCTUnwrap(try mission().terrain?.cliff)
        XCTAssertGreaterThan(cliff.rangeFactor, 1)
        XCTAssertGreaterThan(cliff.airRangeFactor, cliff.rangeFactor)
    }

    func testFlyersOnlyOnTheAirLineFromWaveTwo() throws {
        let config = try mission()
        let airRoute = config.map.groundPaths.count
        let first = try XCTUnwrap(config.waves.firstIndex { $0.groups.contains { $0.enemy == .shadowFlyer } })
        XCTAssertEqual(first, 1, "Welle 2")
        for wave in config.waves {
            for group in wave.groups {
                if group.enemy == .shadowFlyer { XCTAssertEqual(group.path, airRoute) }
                else { XCTAssertLessThan(group.path ?? 0, airRoute) }
            }
        }
    }

    func testSporeOnlyLosesOnFirstPlay() throws {
        let play = try XCTUnwrap(FirstPlay.all(races: [.dwarves]).first { $0.node == "2-3" })
        let sim = Simulation(config: play.greedyConfig)
        let order = Array(repeating: StrategyStep.build(.spore), count: LabConfig.standard.monocultureSteps)
        XCTAssertLessThan(sim.reserve(order, castsAbility: true, lab: .standard), 1)
    }
}
