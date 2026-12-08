import XCTest
@testable import OddlingsCore
@testable import OddlingsLab

/// R2-B Teil 1 (D-367 bis D-371): Region 2 im Bündel, ein Fortschritt für die Welt, Mission 2-1.
final class RegionTwoTests: XCTestCase {
    private func progress(_ pairs: [(String, Int)]) -> CampaignProgress {
        CampaignProgress(records: pairs.map { MissionRecord(mission: $0.0, bestStars: $0.1) })
    }

    // MARK: Regionen

    func testWorldLoadsBothRegionsInWorldOrder() throws {
        let campaigns = try CampaignConfig.world()
        XCTAssertEqual(campaigns.map(\.id), ["region-01", "region-02"])
        let ids = campaigns.flatMap { $0.nodes.map(\.id) }
        XCTAssertEqual(ids.count, Set(ids).count, "Kennungen sind weltweit eindeutig (D-355)")
        XCTAssertNoThrow(try WorldConfig.bundled(campaigns: campaigns))
    }

    func testRegionTwoShowsAllNineMainNodesWithBuiltOnesOpen() throws {
        let region = try CampaignConfig.bundled(named: "region-02")
        XCTAssertEqual(region.nodes.map(\.id), ["2-1", "2-2", "2-3", "2-4", "2-5a", "2-6a", "2-5b", "2-6b", "2-7"])
        XCTAssertEqual(region.nodes.first { $0.kind == .boss }?.id, "2-7")
        let fresh = CampaignProgress()
        XCTAssertEqual(region.state(of: region.nodes[0], progress: fresh), .open)
        XCTAssertEqual(region.nodes[0].novelty, .serpentine)
        let won = progress([("2-1", 2)])
        XCTAssertEqual(region.state(of: region.nodes[1], progress: won), .open, "2-2 ist gebaut (0.70.1)")
        XCTAssertEqual(region.nodes[1].novelty, .flyers)
        let wonTwo = progress([("2-1", 2), ("2-2", 1)])
        XCTAssertEqual(region.state(of: region.nodes[2], progress: wonTwo), .open, "2-3 ist gebaut (0.70.2)")
        XCTAssertEqual(region.nodes[2].novelty, .snowAndCliff)
        let wonThree = progress([("2-1", 2), ("2-2", 1), ("2-3", 1)])
        XCTAssertEqual(region.state(of: region.nodes[3], progress: wonThree), .open, "2-4 ist gebaut (0.71.0)")
        XCTAssertEqual(region.nodes[3].novelty, .shieldBearer)
        let wonFour = progress([("2-1", 2), ("2-2", 1), ("2-3", 1), ("2-4", 1)])
        XCTAssertEqual(region.state(of: region.nodes[4], progress: wonFour), .open, "2-5a ist gebaut (0.72.0)")
        XCTAssertEqual(region.nodes[4].novelty, .avalanche)
        let wonFive = progress([("2-1", 2), ("2-2", 1), ("2-3", 1), ("2-4", 1), ("2-5a", 1)])
        XCTAssertEqual(region.state(of: region.nodes[5], progress: wonFive), .open, "2-6a ist gebaut (0.80.1)")
        let wonFiveB = progress([("2-1", 2), ("2-2", 1), ("2-3", 1), ("2-4", 1), ("2-5b", 1)])
        XCTAssertEqual(region.state(of: region.nodes[7], progress: wonFiveB), .open, "2-6b ist gebaut (0.80.2)")
        let wonSix = progress([("2-1", 2), ("2-2", 1), ("2-3", 1), ("2-4", 1), ("2-5b", 1), ("2-6b", 1)])
        XCTAssertEqual(region.state(of: region.nodes[8], progress: wonSix), .inPreparation, "ungebaut steht „in Arbeit“ (D-369)")
        XCTAssertEqual(region.state(of: region.nodes[6], progress: wonFour), .open, "2-5b ist gebaut (0.72.1)")
        XCTAssertEqual(region.nodes[6].novelty, .tunnel)
    }

    func testRegionTwoOpensOnlyAfterTheMoorKing() throws {
        let campaigns = try CampaignConfig.world()
        let world = try WorldConfig.bundled(campaigns: campaigns)
        let two = try XCTUnwrap(world.region("r2"))
        XCTAssertFalse(world.state(of: two, campaigns: campaigns, progress: CampaignProgress()).isEnterable)
        let afterBoss = progress([("m7", 1), ("2-1", 2)])
        XCTAssertEqual(world.state(of: two, campaigns: campaigns, progress: afterBoss), .open(stars: 2, maximum: 27),
                       "Sterne zählen nur die eigenen Knoten")
        XCTAssertEqual(world.region(containing: "2-1", campaigns: campaigns)?.id, "r2")
    }

    func testSaveKeepsNodesOfBothRegions() throws {
        let campaigns = try CampaignConfig.world()
        var save = SaveGame()
        save.progress = progress([("m7", 3), ("2-1", 2)])
        let data = try SaveGameCodec.encode(save)
        let decoded = try SaveGameCodec.decode(data, campaigns: campaigns)
        XCTAssertEqual(decoded.save.progress, save.progress)
        XCTAssertEqual(decoded.dropped, [])
        let regionOneOnly = try SaveGameCodec.decode(data, campaign: try CampaignConfig.regionOne())
        XCTAssertEqual(regionOneOnly.dropped, [.unknownMission("2-1")], "eine einzelne Region kennt 2-1 nicht")
    }

    func testEquipmentAndHeroesValidateAgainstTheWorld() throws {
        let campaigns = try CampaignConfig.world()
        XCTAssertNoThrow(try EquipmentTable.bundled(campaigns: campaigns))
        XCTAssertNoThrow(try HeroTable.bundled(campaigns: campaigns))
        XCTAssertEqual(campaigns.maximumStars, campaigns[0].maximumStars + campaigns[1].maximumStars)
        XCTAssertEqual(campaigns.campaign(containing: "2-1")?.id, "region-02")
        XCTAssertNil(campaigns.node("2-9"))
    }

    // MARK: Mission 2-1 (D-370)

    private func verticalRuns(_ path: [Point]) -> [(x: Double, from: Double, to: Double)] {
        zip(path, path.dropFirst()).compactMap { a, b in
            a.x == b.x ? (a.x, min(a.y, b.y), max(a.y, b.y)) : nil
        }
    }

    func testPassFootIsASerpentineWithThreeTurns() throws {
        let config = try BalanceConfig.bundledMission(named: "mission-2-1")
        let path = config.map.path
        let runs = verticalRuns(path)
        XCTAssertEqual(runs.count, 4, "vier Hangstücke")
        // Eine Kehre: zwei Hangstücke, verbunden über ein kurzes Querstück, in Gegenrichtung.
        var turns = 0
        for index in 1..<(path.count - 2) {
            let before = path[index].y - path[index - 1].y, after = path[index + 2].y - path[index + 1].y
            if path[index].y == path[index + 1].y, before * after < 0 { turns += 1 }
        }
        XCTAssertEqual(turns, 3, "der Weg kehrt dreimal am Hang")
        XCTAssertNil(config.map.paths, "ein Weg, kein zweiter Eingang")
        XCTAssertEqual(config.towers[.watch]?.hitsAir, true, "Region 2: Wachturm trifft Flieger (D-362)")
        XCTAssertEqual(config.towers[.lightning]?.hitsAir, true)
        XCTAssertNil(config.towers[.spore]?.hitsAir)
    }

    func testEveryHillsideIslandSeesTwoRuns() throws {
        let config = try BalanceConfig.bundledMission(named: "mission-2-1")
        let range = try XCTUnwrap(config.towers[.watch]?.range)
        let runs = verticalRuns(config.map.path)
        for zone in config.map.zones ?? [] where zone.id.hasPrefix("hang-") || zone.kind == .height {
            for cell in zone.cells {
                let seen = runs.filter { run in
                    let y = min(max(cell.center.y, run.from), run.to)
                    return hypot(cell.center.x - run.x, cell.center.y - y) <= range
                }
                XCTAssertGreaterThanOrEqual(seen.count, 2, "\(zone.id) \(cell): ein Turm am Hang sieht zwei Hangstücke")
            }
        }
    }

    // MARK: Labor (D-371)

    func testLabPlaysTwoOneAfterRegionOneWithThreeStars() throws {
        let plays = try FirstPlay.all(races: [.dwarves])
        let two = try XCTUnwrap(plays.first { $0.node == "2-1" })
        let regionOne = try CampaignConfig.regionOne()
        for node in regionOne.nodes where node.kind != .side {
            XCTAssertEqual(two.progress.stars(for: node.id), StarRating.maximum, node.id)
        }
        let firstOfRegionTwo = try XCTUnwrap(plays.firstIndex { $0.node == "2-1" })
        XCTAssertTrue(plays[..<firstOfRegionTwo].allSatisfy { !$0.node.hasPrefix("2-") }, "Region 2 nach Region 1")
        XCTAssertEqual(two.withoutProgress.progress, CampaignProgress())
        XCTAssertEqual(two.withoutProgress.unlockedRows, 0)
    }

    /// D-371: Wer Region 1 überspringt (neuer Spielstand, keine Sterne, kein Talent,
    /// keine Ausrüstung), muss 2-1 mit der besten Bauweise noch knapp schaffen.
    func testBestBuildWinsTwoOneWithoutProgress() throws {
        let floor = 1.02
        let lab = LabConfig.standard
        for race in [Race.dwarves, .elves] {
            let play = try XCTUnwrap(FirstPlay.all(races: [race]).first { $0.node == "2-1" }).withoutProgress
            let sim = Simulation(config: play.greedyConfig)
            let best = Strategies.of(play.mission).map { sim.reserve($0.order, castsAbility: true, lab: lab) }.max()
            XCTAssertGreaterThanOrEqual(try XCTUnwrap(best), floor, "\(race): beste Bauweise ohne Fortschritt")
        }
    }

    /// D-372: 2-1 steht im Schnee; die Gestalt wird ein Bildname und ist nur aus Kleinbuchstaben.
    func testPassFootHasSnowFortressAndSkinIsChecked() throws {
        var config = try BalanceConfig.bundledMission(named: "mission-2-1")
        XCTAssertEqual(config.map.fortressSkin, "snow")
        XCTAssertTrue(config.issues().isEmpty)
        for bad in ["", "../icon", "Snow", "snow_2", String(repeating: "a", count: 17)] {
            config.map.fortressSkin = bad
            XCTAssertTrue(config.issues().contains(ConfigIssue(field: "map.fortressSkin", rule: .badFortressSkin)), bad)
        }
        XCTAssertNil(try BalanceConfig.bundledMission(named: "mission-07").map.fortressSkin, "Region 1 bleibt")
    }
}
