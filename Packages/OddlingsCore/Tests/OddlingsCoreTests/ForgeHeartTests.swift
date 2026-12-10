import XCTest
@testable import OddlingsCore
@testable import OddlingsLab

/// R2-D Teil 4 (D-435 bis D-439): Mission 2-6b „Schmiedeherz“: Hexen unter dem Schild,
/// der Stollen als Bekanntes im Mittelstück.
final class ForgeHeartTests: XCTestCase {
    private func mission() throws -> BalanceConfig { try BalanceConfig.bundledMission(named: "mission-2-6b") }

    func testMissionLoadsWithTunnelInTheMiddle() throws {
        let config = try mission()
        XCTAssertTrue(config.issues().isEmpty, "\(config.issues())")
        XCTAssertEqual(config.waves.count, 12, "D-435: zwölf Wellen")
        let tunnel = try XCTUnwrap(config.map.tunnels?.first, "Stollen als Bekanntes")
        let length = PathGeometry(points: config.map.groundPaths[tunnel.path]).length
        XCTAssertGreaterThan(tunnel.from, length / 3, "D-437: der Stollen liegt hinter dem Eingang im Mittelstück")
        XCTAssertLessThan(tunnel.to, length * 2 / 3, "und lässt das Tor frei")
        XCTAssertNil(config.map.avalanche)
    }

    /// D-436: Die Hexe läuft so schnell wie der Schildträger und startet kurz nach ihm.
    func testWitchWalksAtTheShieldBearersPace() throws {
        let config = try mission()
        XCTAssertEqual(config.enemies[.witch]?.speed, config.enemies[.shieldBearer]?.speed)
        let escorted = config.waves.filter { wave in
            guard let shield = wave.groups.first(where: { $0.enemy == .shieldBearer }),
                  let witch = wave.groups.first(where: { $0.enemy == .witch }) else { return false }
            return (witch.delay ?? 0) > (shield.delay ?? 0) && (witch.path ?? 0) == (shield.path ?? 0)
        }
        XCTAssertGreaterThanOrEqual(escorted.count, 5)
    }

    /// D-436: In Welle 6 steht die Hexe hinter einem Schild: ein Treffer von vorn wird kleiner.
    func testWitchIsCoveredFromTheFront() throws {
        var config = try mission()
        config.mission.fortressLives = 10_000
        let sim = Simulation(config: config)
        var state = sim.newGame(seed: 3)
        var covered = false
        while !state.isOver && state.waveIndex < 7 && !covered {
            sim.step(&state)
            for (index, enemy) in state.enemies.enumerated() where enemy.kind == .witch && enemy.hp > 0 && !sim.isHidden(enemy) {
                let route = sim.map.route(enemy.route)
                let front = route.position(at: enemy.distance + 2)
                if sim.shieldScale(for: index, in: state.enemies, from: front) < 1 { covered = true }
            }
        }
        XCTAssertTrue(covered, "keine Hexe lief je unter einem Schild")
    }

    func testNodeOpensAfterDeepHall() throws {
        let region = try CampaignConfig.bundled(named: "region-02")
        let node = try XCTUnwrap(region.nodes.first { $0.id == "2-6b" })
        XCTAssertEqual(node.mission, "mission-2-6b")
        XCTAssertEqual(node.requires, ["2-5b"])
    }

    /// D-439: Blitz allein verliert beim ersten Spielen.
    func testLightningOnlyLosesOnFirstPlay() throws {
        for play in try FirstPlay.all(races: Race.allCases) where play.node == "2-6b" {
            let sim = Simulation(config: play.greedyConfig)
            let order = Array(repeating: StrategyStep.build(.lightning), count: LabConfig.standard.monocultureSteps)
            XCTAssertLessThan(sim.reserve(order, castsAbility: true, lab: .standard), 1, "\(play.race)")
        }
    }
}
