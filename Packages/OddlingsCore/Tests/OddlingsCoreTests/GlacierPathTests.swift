import XCTest
@testable import OddlingsCore
@testable import OddlingsLab

/// R2-D Teil 1 (D-417 bis D-419): Mission 2-5a „Gletscherweg“ mit der ersten Lawine.
final class GlacierPathTests: XCTestCase {
    private func mission() throws -> BalanceConfig { try BalanceConfig.bundledMission(named: "mission-2-5a") }

    func testMissionLoadsWithAvalancheInWaveSeven() throws {
        let config = try mission()
        XCTAssertTrue(config.issues().isEmpty, "\(config.issues())")
        XCTAssertEqual(config.waves.count, 12, "D-417: zwölf Wellen")
        let avalanche = try XCTUnwrap(config.map.avalanche)
        XCTAssertEqual(avalanche.wave, 7)
        XCTAssertEqual(avalanche.path, 0, "der kurze Weg wird verschüttet")
        XCTAssertGreaterThan(PathGeometry(points: config.map.groundPaths[avalanche.detour]).length,
                             PathGeometry(points: config.map.path).length, "der Umweg ist länger")
        XCTAssertTrue(config.waves.contains { $0.groups.contains { $0.enemy == .shieldBearer } }, "Schildträger als Bekanntes")
        XCTAssertNotNil(config.map.airPaths, "Flieger als Bekanntes")
    }

    /// D-413: Vor der Lawine kommt der kurze Weg vor, danach nur noch der Umweg.
    func testShortPathUsedBeforeOnlyDetourAfter() throws {
        let config = try mission()
        let avalanche = try XCTUnwrap(config.map.avalanche)
        let before = config.waves[..<(avalanche.wave - 1)].flatMap(\.groups)
        XCTAssertTrue(before.contains { ($0.path ?? 0) == avalanche.path })
        XCTAssertTrue(before.contains { ($0.path ?? 0) == avalanche.detour }, "der Umweg ist schon vorher bekannt")
        let after = config.waves[(avalanche.wave - 1)...].flatMap(\.groups)
        XCTAssertFalse(after.contains { ($0.path ?? 0) == avalanche.path })
    }

    /// D-418: Der Knoten trägt die Neuheit.
    func testNodeShowsAvalancheNovelty() throws {
        let region = try CampaignConfig.bundled(named: "region-02")
        let node = try XCTUnwrap(region.nodes.first { $0.id == "2-5a" })
        XCTAssertEqual(node.mission, "mission-2-5a")
        XCTAssertEqual(node.novelty, .avalanche)
    }

    /// D-419: Wer nur am kurzen Ast baut, hat nach der Lawine nichts mehr am Weg. Dieselben
    /// Türme am Ende erlegen danach viel mehr Läufer.
    func testBuildingOnlyForNowStopsWorkingAfterTheAvalanche() throws {
        var config = try mission()
        config.mission.startGold = 100_000
        config.mission.fortressLives = 10_000
        let avalanche = try XCTUnwrap(config.map.avalanche)
        let sim = Simulation(config: config)
        func cells(_ ids: [String]) -> [Cell] {
            sim.map.buildableCells.filter { cell in ids.contains(sim.map.zone(of: cell)?.id ?? "") }
        }
        let now = cells(["eisfeld"])
        let later = cells(["torfeld", "eiswand"])
        let count = min(now.count, later.count)
        XCTAssertGreaterThanOrEqual(count, 4)
        /// Erlegte Bodengegner vor und nach der Lawine.
        func groundKills(_ spots: [Cell]) -> (before: Int, after: Int) {
            var state = sim.newGame(seed: 7)
            let commands = spots.prefix(count).map { Command.build(.watch, $0) }
            sim.step(&state, commands: commands)
            XCTAssertEqual(state.towers.count, count)
            var kills = (before: 0, after: 0)
            while !state.isOver {
                let walkers = Set(state.enemies.filter { !sim.isFlying($0) }.map(\.id))
                for event in sim.step(&state) {
                    guard case .enemyKilled(let id, _) = event, walkers.contains(id) else { continue }
                    if state.waveIndex >= avalanche.wave - 1 { kills.after += 1 } else { kills.before += 1 }
                }
            }
            return kills
        }
        let onlyNow = groundKills(now)
        let atTheEnd = groundKills(later)
        XCTAssertGreaterThan(onlyNow.before, 0, "der kurze Ast trägt vor der Lawine")
        XCTAssertLessThan(onlyNow.after * 4, atTheEnd.after, "nur kurzer Ast \(onlyNow), am Ende \(atTheEnd)")
    }

    /// D-419: Jede Monokultur verliert beim ersten Spielen.
    func testLightningOnlyLosesOnFirstPlay() throws {
        for play in try FirstPlay.all(races: Race.allCases) where play.node == "2-5a" {
            let sim = Simulation(config: play.greedyConfig)
            let order = Array(repeating: StrategyStep.build(.lightning), count: LabConfig.standard.monocultureSteps)
            XCTAssertLessThan(sim.reserve(order, castsAbility: true, lab: .standard), 1, "\(play.race)")
        }
    }
}
