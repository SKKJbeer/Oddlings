import XCTest
@testable import OddlingsCore
@testable import OddlingsLab

/// R2-D Teil 3 (D-430 bis D-434): Mission 2-6a „Eisbruch“, zwei Eingänge, Flieger und
/// Schildträger zusammen, Lawine als Bekanntes.
final class IceFallTests: XCTestCase {
    private func mission() throws -> BalanceConfig { try BalanceConfig.bundledMission(named: "mission-2-6a") }

    func testMissionLoadsWithTwoEntrancesAndAnAvalanche() throws {
        let config = try mission()
        XCTAssertTrue(config.issues().isEmpty, "\(config.issues())")
        XCTAssertEqual(config.waves.count, 12, "D-430: zwölf Wellen")
        let starts = config.map.groundPaths.map { $0[0] }
        XCTAssertEqual(Set(starts.map { "\($0.x),\($0.y)" }).count, 2, "zwei Eingänge: West und Süd")
        let avalanche = try XCTUnwrap(config.map.avalanche, "Lawine als Bekanntes")
        XCTAssertEqual(avalanche.wave, 6)
        XCTAssertNotNil(config.map.airPaths, "Flieger")
        XCTAssertNil(config.map.tunnels, "kein Stollen auf dem oberen Ast")
    }

    /// D-431: Ab Welle 3 kommt der Südeingang dazu; vorher nur Westen.
    func testSouthEntranceFromWaveThree() throws {
        let config = try mission()
        let south = config.map.groundPaths.firstIndex { $0[0].y >= Double(config.map.height) }
        let route = try XCTUnwrap(south)
        let first = config.waves.firstIndex { $0.groups.contains { $0.path == route } }
        XCTAssertEqual(first, 2, "erst in Welle 3")
    }

    /// D-432: Flieger und Schildträger in derselben Welle, mehrmals.
    func testFlyersAndShieldBearersTogether() throws {
        let config = try mission()
        let together = config.waves.filter { wave in
            wave.groups.contains { $0.enemy == .shieldBearer } && wave.groups.contains { $0.enemy == .shadowFlyer }
        }
        XCTAssertGreaterThanOrEqual(together.count, 3)
    }

    /// D-433: Das Vorfeld sieht den Südeingang nicht; wer nur dort baut, lässt ihn frei.
    func testOutpostDoesNotSeeTheSouthEntrance() throws {
        let config = try mission()
        let map = MissionMap(config: config.map)
        let range = try XCTUnwrap(config.towers[.watch]).range
        let south = try XCTUnwrap(config.map.groundPaths.firstIndex { $0[0].y >= Double(config.map.height) })
        let geometry = PathGeometry(points: config.map.groundPaths[south])
        let outpost = map.buildableCells.filter { map.zone(of: $0)?.id == "vorfeld" }
        XCTAssertFalse(outpost.isEmpty)
        for cell in outpost {
            XCTAssertEqual(geometry.coverage(around: cell.center, radius: range), 0, "\(cell)")
        }
        let gorge = map.buildableCells.filter { map.zone(of: $0)?.id == "schlucht" }
        XCTAssertTrue(gorge.contains { geometry.coverage(around: $0.center, radius: range) > 0 })
    }

    func testNodeOpensAfterGlacierPath() throws {
        let region = try CampaignConfig.bundled(named: "region-02")
        let node = try XCTUnwrap(region.nodes.first { $0.id == "2-6a" })
        XCTAssertEqual(node.mission, "mission-2-6a")
        XCTAssertEqual(node.requires, ["2-5a"])
    }

    /// D-434: Jede Monokultur verliert beim ersten Spielen.
    func testLightningOnlyLosesOnFirstPlay() throws {
        for play in try FirstPlay.all(races: Race.allCases) where play.node == "2-6a" {
            let sim = Simulation(config: play.greedyConfig)
            let order = Array(repeating: StrategyStep.build(.lightning), count: LabConfig.standard.monocultureSteps)
            XCTAssertLessThan(sim.reserve(order, castsAbility: true, lab: .standard), 1, "\(play.race)")
        }
    }
}
