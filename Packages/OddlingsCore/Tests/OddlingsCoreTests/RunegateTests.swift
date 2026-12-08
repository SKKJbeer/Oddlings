import XCTest
@testable import OddlingsCore
@testable import OddlingsLab

/// R2-C (D-390 bis D-398): Mission 2-4 „Runentor“ mit den ersten Schildträgern.
final class RunegateTests: XCTestCase {
    private func mission() throws -> BalanceConfig { try BalanceConfig.bundledMission(named: "mission-2-4") }

    func testMissionLoadsWithShieldBearerAndNoBoss() throws {
        let config = try mission()
        XCTAssertTrue(config.issues().isEmpty, "\(config.issues())")
        XCTAssertEqual(config.waves.count, 11, "D-395: elf Wellen")
        XCTAssertFalse(config.waves.contains { $0.groups.contains { config.enemies[$0.enemy]?.boss != nil } })
        let shield = try XCTUnwrap(config.enemies[.shieldBearer]?.shield)
        XCTAssertGreaterThan(shield.frontScale, 0)
        XCTAssertLessThan(shield.frontScale, 1)
        XCTAssertNotNil(config.map.snowdrifts, "Wehe als Bekanntes")
        XCTAssertNotNil(config.map.airPaths, "Flieger als Bekanntes")
    }

    /// D-395: Schildträger ab Welle 3 und dort immer vorn, damit sie die Läufer decken.
    func testShieldBearersFromWaveThreeLeadingTheirWave() throws {
        let config = try mission()
        let first = try XCTUnwrap(config.waves.firstIndex { $0.groups.contains { $0.enemy == .shieldBearer } })
        XCTAssertEqual(first, 2, "Welle 3")
        for (index, wave) in config.waves.enumerated() {
            guard let bearers = wave.groups.firstIndex(where: { $0.enemy == .shieldBearer }) else { continue }
            XCTAssertEqual(bearers, 0, "Welle \(index + 1): Träger zuerst")
            XCTAssertEqual(wave.groups[bearers].delay ?? 0, 0, "Welle \(index + 1)")
            let followers = wave.groups.dropFirst().filter { $0.enemy == .raider }
            XCTAssertTrue(followers.allSatisfy { ($0.delay ?? 0) > 0 }, "Welle \(index + 1): Plünderer laufen nach")
        }
    }

    /// D-397: Der Knoten trägt die Neuheit.
    func testNodeShowsShieldBearerNovelty() throws {
        let region = try CampaignConfig.bundled(named: "region-02")
        let node = try XCTUnwrap(region.nodes.first { $0.id == "2-4" })
        XCTAssertEqual(node.mission, "mission-2-4")
        XCTAssertEqual(node.novelty, .shieldBearer)
    }

    /// D-398: Der Schild macht die Mission spürbar schwerer. Dieselbe Bauweise behält
    /// ohne ihn deutlich mehr Reserve; sonst wäre der Schildträger nur ein Plünderer.
    func testShieldMakesTheMissionHarder() throws {
        let play = try XCTUnwrap(FirstPlay.all(races: [.dwarves]).first { $0.node == "2-4" })
        let order = try XCTUnwrap(play.greedyConfig.simStrategies?["Mix mit freier Wahl"])
        let with = Simulation(config: play.greedyConfig).reserve(order, castsAbility: true)
        var plain = play.greedyConfig
        plain.enemies[.shieldBearer]?.shield = nil
        let without = Simulation(config: plain).reserve(order, castsAbility: true)
        XCTAssertGreaterThan(without - with, 0.05, "mit Schild \(with), ohne \(without)")
    }

    /// D-398: Blitz allein verliert, obwohl er hinter den Schild springt.
    func testLightningOnlyLosesOnFirstPlay() throws {
        for play in try FirstPlay.all(races: Race.allCases) where play.node == "2-4" {
            let sim = Simulation(config: play.greedyConfig)
            let order = Array(repeating: StrategyStep.build(.lightning), count: LabConfig.standard.monocultureSteps)
            XCTAssertLessThan(sim.reserve(order, castsAbility: true, lab: .standard), 1, "\(play.race)")
        }
    }
}
