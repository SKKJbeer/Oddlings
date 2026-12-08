import XCTest
@testable import OddlingsCore
@testable import OddlingsLab

/// R2-D Teil 2 (D-426 bis D-429): Mission 2-5b „Tiefenhalle“ mit dem ersten Stollen.
final class DeepHallTests: XCTestCase {
    private func mission() throws -> BalanceConfig { try BalanceConfig.bundledMission(named: "mission-2-5b") }

    func testMissionLoadsWithOneTunnel() throws {
        let config = try mission()
        XCTAssertTrue(config.issues().isEmpty, "\(config.issues())")
        XCTAssertEqual(config.waves.count, 12, "D-426: zwölf Wellen")
        let tunnels = try XCTUnwrap(config.map.tunnels)
        XCTAssertEqual(tunnels.count, 1)
        XCTAssertEqual(tunnels[0].path, 0)
        XCTAssertTrue(config.waves.contains { $0.groups.contains { $0.enemy == .shieldBearer } }, "Schildträger als Bekanntes")
        XCTAssertNotNil(config.map.airPaths, "Flieger als Bekanntes")
    }

    /// D-426: Über dem Berg liegt keine Insel; jede Insel deckt sichtbaren Weg.
    func testNoIslandAboveTheMountain() throws {
        let sim = Simulation(config: try mission())
        let range = try XCTUnwrap(sim.config.towers[.watch]?.range)
        for zone in sim.map.zones {
            let best = sim.map.buildableCells.filter { sim.map.zone(of: $0)?.id == zone.id }
                .map { sim.map.coverage(around: $0.center, radius: range, includesAir: false) }.max() ?? 0
            XCTAssertGreaterThan(best, 0, "Insel \(zone.id) sieht keinen sichtbaren Weg")
        }
    }

    /// D-427: Der Knoten trägt die Neuheit.
    func testNodeShowsTunnelNovelty() throws {
        let region = try CampaignConfig.bundled(named: "region-02")
        let node = try XCTUnwrap(region.nodes.first { $0.id == "2-5b" })
        XCTAssertEqual(node.mission, "mission-2-5b")
        XCTAssertEqual(node.novelty, .tunnel)
    }

    /// D-429: Wachtürme, die nur das Stück im Berg erreichen, erlegen keinen Läufer; dieselbe
    /// Zahl am Ausgang schon.
    func testTowersAboveTheMountainKillNothing() throws {
        var config = try mission()
        config.mission.startGold = 100_000
        config.mission.fortressLives = 10_000
        config.map.zones = nil
        let sim = Simulation(config: config)
        var open = config
        open.map.tunnels = nil
        open.terrain = nil
        let openMap = MissionMap(config: open.map)
        let range = try XCTUnwrap(config.towers[.watch]?.range)
        let above = sim.map.buildableCells.filter {
            sim.map.coverage(around: $0.center, radius: range, includesAir: false) == 0
                && openMap.coverage(around: $0.center, radius: range, includesAir: false) > 1
        }
        XCTAssertGreaterThanOrEqual(above.count, 3, "Zellen, die nur den Berg sehen")
        let exit = try mission()
        let exitSim = Simulation(config: exit)
        let atExit = exitSim.map.buildableCells.filter { ["mundloch", "biegung"].contains(exitSim.map.zone(of: $0)?.id ?? "") }
        func groundKills(_ spots: [Cell]) -> Int {
            var state = sim.newGame(seed: 7)
            sim.step(&state, commands: spots.prefix(3).map { Command.build(.watch, $0) })
            XCTAssertEqual(state.towers.count, 3)
            var kills = 0
            while !state.isOver && state.waveIndex < 4 {
                let walkers = Set(state.enemies.filter { !sim.isFlying($0) }.map(\.id))
                for event in sim.step(&state) {
                    if case .enemyKilled(let id, _) = event, walkers.contains(id) { kills += 1 }
                }
            }
            return kills
        }
        XCTAssertEqual(groundKills(above), 0)
        XCTAssertGreaterThan(groundKills(atExit), 0)
    }

    /// D-428: Blitz allein verliert beim ersten Spielen.
    func testLightningOnlyLosesOnFirstPlay() throws {
        for play in try FirstPlay.all(races: Race.allCases) where play.node == "2-5b" {
            let sim = Simulation(config: play.greedyConfig)
            let order = Array(repeating: StrategyStep.build(.lightning), count: LabConfig.standard.monocultureSteps)
            XCTAssertLessThan(sim.reserve(order, castsAbility: true, lab: .standard), 1, "\(play.race)")
        }
    }
}
