import XCTest
@testable import OddlingsCore

/// Weltkarte W-1 (D-355 bis D-359): Laden, Prüfung und Zustände je Region aus dem Fortschritt.
final class WorldTests: XCTestCase {
    private func campaign(_ id: String, prefix: String) -> CampaignConfig {
        CampaignConfig(id: id, nodes: [
            CampaignNode(id: "\(prefix)1", kind: .main, mission: "m", position: Point(x: 0.1, y: 0.5)),
            CampaignNode(id: "\(prefix)boss", kind: .boss, mission: "m", position: Point(x: 0.9, y: 0.5),
                         requires: ["\(prefix)1"]),
        ])
    }

    private func world(_ regions: [WorldRegion]? = nil) -> WorldConfig {
        WorldConfig(id: "w", aspect: 1.6, regions: regions ?? [
            WorldRegion(id: "a", campaign: "ca", rect: WorldRect(x: 0, y: 0.5, width: 0.3, height: 0.3)),
            WorldRegion(id: "b", campaign: "cb", rect: WorldRect(x: 0.4, y: 0.5, width: 0.3, height: 0.3), after: "a",
                        purchase: true),
            WorldRegion(id: "c", rect: WorldRect(x: 0, y: 0, width: 0.3, height: 0.3), after: "b"),
            WorldRegion(id: "d", rect: WorldRect(x: 0.5, y: 0, width: 0.3, height: 0.3), expansion: true),
        ])
    }

    private var campaigns: [CampaignConfig] { [campaign("ca", prefix: "a"), campaign("cb", prefix: "b")] }

    private func progress(_ pairs: [(String, Int)]) -> CampaignProgress {
        CampaignProgress(records: pairs.map { MissionRecord(mission: $0.0, bestStars: $0.1) })
    }

    // MARK: Zustände

    func testStartRegionOpenOthersUnderClouds() {
        let config = world(), fresh = CampaignProgress()
        XCTAssertEqual(config.state(of: config.regions[0], campaigns: campaigns, progress: fresh), .open(stars: 0, maximum: 6))
        XCTAssertEqual(config.state(of: config.regions[1], campaigns: campaigns, progress: fresh), .locked(.after("a")))
        XCTAssertEqual(config.state(of: config.regions[2], campaigns: campaigns, progress: fresh), .locked(.after("b")))
        XCTAssertEqual(config.state(of: config.regions[3], campaigns: campaigns, progress: fresh), .locked(.expansion))
        XCTAssertEqual(config.pendingReveals(campaigns: campaigns, progress: fresh, seen: []), [], "die Startregion braucht keinen Moment")
    }

    func testStarsCountOnlyTheRegionsOwnNodes() {
        let config = world()
        let played = progress([("a1", 2), ("aboss", 0), ("b1", 3)])
        XCTAssertEqual(config.state(of: config.regions[0], campaigns: campaigns, progress: played), .open(stars: 2, maximum: 6))
    }

    func testBossOpensNextRegionWithPurchaseTreatedAsFulfilled() {
        let config = world()
        let won = progress([("a1", 3), ("aboss", 1)])
        XCTAssertEqual(config.state(of: config.regions[0], campaigns: campaigns, progress: won), .completed(stars: 4, maximum: 6))
        XCTAssertEqual(config.state(of: config.regions[1], campaigns: campaigns, progress: won), .open(stars: 0, maximum: 6),
                       "Vollversion gilt bis Phase 5 als erfüllt (D-352)")
        XCTAssertEqual(config.pendingReveals(campaigns: campaigns, progress: won, seen: []), ["b"])
        XCTAssertEqual(config.pendingReveals(campaigns: campaigns, progress: won, seen: ["b"]), [], "das Aufreißen läuft einmal")
    }

    func testUnbuiltRegionComesSoonAfterItsGate() {
        let config = world()
        let both = progress([("aboss", 1), ("bboss", 2)])
        XCTAssertEqual(config.state(of: config.regions[2], campaigns: campaigns, progress: both), .comingSoon)
        XCTAssertTrue(WorldRegionState.comingSoon.isRevealed)
        XCTAssertFalse(WorldRegionState.comingSoon.isEnterable)
        XCTAssertEqual(config.state(of: config.regions[3], campaigns: campaigns, progress: both), .locked(.expansion),
                       "eine Erweiterung bleibt unter Wolken")
        XCTAssertEqual(config.pendingReveals(campaigns: campaigns, progress: both, seen: ["b"]), ["c"])
    }

    func testRegionWithoutCampaignHasNoBoss() {
        let config = world()
        XCTAssertFalse(config.bossDefeated("c", campaigns: campaigns, progress: progress([("aboss", 1)])))
        XCTAssertEqual(config.region(containing: "bboss", campaigns: campaigns)?.id, "b")
        XCTAssertNil(config.region(containing: "zz", campaigns: campaigns))
    }

    // MARK: Prüfung

    func testValidWorldHasNoIssues() {
        XCTAssertEqual(world().issues(campaigns: campaigns), [])
    }

    func testRejectsOverlapOutsideAndBadOrder() {
        let broken = world([
            WorldRegion(id: "a", campaign: "ca", rect: WorldRect(x: 0, y: 0.5, width: 0.3, height: 0.3), after: "b"),
            WorldRegion(id: "b", rect: WorldRect(x: 0.2, y: 0.6, width: 0.9, height: 0.3), after: "x"),
            WorldRegion(id: "b", rect: WorldRect(x: 0, y: 0, width: 0.1, height: 0.1)),
        ])
        let rules = broken.issues(campaigns: campaigns).map(\.rule)
        XCTAssertTrue(rules.contains(.afterNotEarlier("b")))
        XCTAssertTrue(rules.contains(.firstNotFree))
        XCTAssertTrue(rules.contains(.rectOutsideImage))
        XCTAssertTrue(rules.contains(.overlaps("a")))
        XCTAssertTrue(rules.contains(.unknownAfter("x")))
        XCTAssertTrue(rules.contains(.duplicateID))
    }

    func testRejectsUnknownCampaignSharedNodesAndWrongAspect() {
        let broken = world([
            WorldRegion(id: "a", campaign: "ca", rect: WorldRect(x: 0, y: 0.5, width: 0.3, height: 0.4)),
            WorldRegion(id: "b", campaign: "ca", rect: WorldRect(x: 0.4, y: 0, width: 0.3, height: 0.3), after: "a"),
            WorldRegion(id: "c", campaign: "zz", rect: WorldRect(x: 0.8, y: 0, width: 0.1, height: 0.1), after: "a"),
        ])
        let rules = broken.issues(campaigns: campaigns).map(\.rule)
        XCTAssertTrue(rules.contains(.aspectMismatch), "Match-Cut: Ausschnitt im Seitenverhältnis der Regionskarte")
        XCTAssertTrue(rules.contains(.duplicateNode("a1")))
        XCTAssertTrue(rules.contains(.unknownCampaign("zz")))
    }

    func testRoadNeedsOneAscendingStopPerRegion() {
        var config = world()
        config.road = [Point(x: 0.1, y: 0.6), Point(x: 0.5, y: 0.6), Point(x: 0.2, y: 0.2), Point(x: 0.6, y: 0.2)]
        config.roadStops = [0, 1, 2, 3]
        XCTAssertEqual(config.issues(campaigns: campaigns), [])
        XCTAssertEqual(config.road(to: "b"), [Point(x: 0.1, y: 0.6), Point(x: 0.5, y: 0.6)])
        XCTAssertEqual(config.road(to: "a"), [], "zur Startregion führt kein Weg")
        config.roadStops = [0, 2, 1, 3]
        XCTAssertEqual(config.issues(campaigns: campaigns).map(\.rule), [.roadStops])
        config.roadStops = [0, 1, 2, 3]
        config.road[1] = Point(x: 1.2, y: 0.5)
        XCTAssertEqual(config.issues(campaigns: campaigns).map(\.rule), [.roadOutsideImage])
    }

    // MARK: Die Datei im Paket

    func testBundledWorldLoadsWithBothRegions() throws {
        let campaigns = try CampaignConfig.world()
        let config = try WorldConfig.bundled(campaigns: campaigns)
        XCTAssertEqual(config.regions.map(\.id), ["r1", "r2", "r3", "r4", "r5"])
        XCTAssertEqual(config.regions.map(\.campaign), ["region-01", "region-02", nil, nil, nil], "Eisengipfel seit 0.70.0 (D-367)")
        XCTAssertEqual(config.regions.filter { $0.expansion == true }.map(\.id), ["r4", "r5"], "Erweiterungen (D-341)")
        let fresh = CampaignProgress()
        XCTAssertEqual(config.state(of: config.regions[0], campaigns: campaigns, progress: fresh),
                       .open(stars: 0, maximum: campaigns[0].maximumStars))
        XCTAssertEqual(config.state(of: config.regions[1], campaigns: campaigns, progress: fresh), .locked(.after("r1")))
        let kingDown = fresh.recording(stars: 1, for: "m7")
        XCTAssertEqual(config.state(of: config.regions[1], campaigns: campaigns, progress: kingDown),
                       .open(stars: 0, maximum: campaigns[1].maximumStars),
                       "nach dem Moorkönig reißen die Wolken über dem Eisengipfel auf, und man kann hinein (0.70.0)")
        XCTAssertEqual(config.state(of: config.regions[2], campaigns: campaigns, progress: kingDown), .locked(.after("r2")))
        XCTAssertEqual(config.pendingReveals(campaigns: campaigns, progress: kingDown, seen: []), ["r2"])
        XCTAssertEqual(config.road(to: "r2").count, 3)
    }

    func testBundledWorldRejectsMissingRegionOne() {
        XCTAssertThrowsError(try WorldConfig.bundled(campaigns: [])) { error in
            guard case WorldError.invalid(let issues) = error else { return XCTFail("\(error)") }
            XCTAssertEqual(issues.map(\.rule), [.unknownCampaign("region-01"), .unknownCampaign("region-02")])
        }
    }

    func testUnreadableWorldIsReportedNotCrashed() {
        XCTAssertThrowsError(try WorldConfig.load(from: Data("{".utf8), campaigns: [])) { error in
            guard case WorldError.unreadable = error else { return XCTFail("\(error)") }
        }
    }
}
