import XCTest
@testable import OddlingsCore

final class CampaignTests: XCTestCase {
    /// Kleine Region mit Gabelung und Nebenmission, unabhängig von region-01.json.
    private func region(_ nodes: [CampaignNode]? = nil) -> CampaignConfig {
        CampaignConfig(id: "test", nodes: nodes ?? [
            CampaignNode(id: "a", kind: .main, mission: "m", position: Point(x: 0.1, y: 0.5)),
            CampaignNode(id: "b", kind: .main, mission: "m", position: Point(x: 0.3, y: 0.5), requires: ["a"]),
            CampaignNode(id: "c1", kind: .main, mission: "m", position: Point(x: 0.5, y: 0.3), requires: ["b"]),
            CampaignNode(id: "c2", kind: .main, position: Point(x: 0.5, y: 0.7), requires: ["b"]),
            CampaignNode(id: "boss", kind: .boss, mission: "m", position: Point(x: 0.9, y: 0.5),
                         requires: ["c1", "c2"], requiresAny: true),
            CampaignNode(id: "side", kind: .side, mission: "m", position: Point(x: 0.2, y: 0.9), stars: 4),
        ])
    }

    private func anyMission(_: String) throws(ConfigError) -> BalanceConfig { TestConfig.make() }

    private func progress(_ pairs: [(String, Int)]) -> CampaignProgress {
        CampaignProgress(records: pairs.map { MissionRecord(mission: $0.0, bestStars: $0.1) })
    }

    func testRegionOneLoadsWithMissionsOneToThreeBuilt() throws {
        let config = try CampaignConfig.regionOne()
        XCTAssertEqual(config.nodes.count, 11, "sieben Hauptmissionen mit zwei Wegen (9 Knoten) und zwei Nebenmissionen")
        XCTAssertEqual(config.nodes.filter { $0.kind == .side }.compactMap(\.stars), [6, 15])
        XCTAssertEqual(config.nodes.filter { $0.kind == .boss }.map(\.id), ["m7"])
        XCTAssertEqual(config.nodes.compactMap(\.mission), ["mvp-mission-01", "mission-02", "mission-03", "mission-04", "mission-05a", "mission-06a", "mission-05b", "mission-06b", "mission-07", "mission-n1", "mission-n2"])
    }

    func testRegionOneStatesAtStartAndAfterMissionOne() throws {
        let config = try CampaignConfig.regionOne()
        let fresh = CampaignProgress()
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m1")), progress: fresh), .open)
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m2")), progress: fresh), .locked(.after(["m1"])))
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("n1")), progress: fresh), .locked(.stars(6)))
        let won = fresh.recording(stars: 3, for: "m1")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m1")), progress: won), .completed(stars: 3))
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m2")), progress: won), .open, "M2 ist gebaut (P2-5)")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m3")), progress: won), .locked(.after(["m2"])))
        XCTAssertEqual(config.continueNode(progress: fresh)?.id, "m1")
        XCTAssertEqual(config.continueNode(progress: won)?.id, "m2", "Weiter mit Mission 2")
        let both = won.recording(stars: 3, for: "m2")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m3")), progress: both), .open, "M3 ist gebaut (P2-6)")
        XCTAssertEqual(config.continueNode(progress: both)?.id, "m3", "Weiter mit Mission 3")
        let three = both.recording(stars: 2, for: "m3")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m4")), progress: three), .open, "M4 ist gebaut (P2-10)")
        XCTAssertEqual(config.continueNode(progress: three)?.id, "m4", "Weiter mit Mission 4")
        let four = three.recording(stars: 1, for: "m4")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m5a")), progress: four), .open, "M5a ist gebaut (P3-1)")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m5b")), progress: four), .open, "M5b ist gebaut (P3-2)")
        XCTAssertEqual(config.continueNode(progress: four)?.id, "m5a", "Weiter auf dem Sumpfpfad")
        let five = four.recording(stars: 1, for: "m5a")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m6a")), progress: five), .open, "M6a ist gebaut (P3-3)")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m6b")), progress: five), .locked(.after(["m5b"])))
        XCTAssertEqual(config.continueNode(progress: five)?.id, "m6a", "Weiter auf dem Sumpfpfad")
        let six = five.recording(stars: 1, for: "m6a")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m7")), progress: six), .open, "M7 nach M6a oder M6b (P3-4)")
        XCTAssertEqual(config.continueNode(progress: six)?.id, "m5b", "Weiter in die Ruinen")
        let both5 = six.recording(stars: 1, for: "m5b")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m6b")), progress: both5), .open, "M6b ist gebaut (P3-3)")
        XCTAssertEqual(config.continueNode(progress: both5)?.id, "m6b")
        let all6 = both5.recording(stars: 1, for: "m6b")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m7")), progress: all6), .open)
        XCTAssertEqual(config.continueNode(progress: all6)?.id, "m7", "Weiter zum Boss")
        let region = all6.recording(stars: 1, for: "m7")
        XCTAssertEqual(config.state(of: try XCTUnwrap(config.node("m7")), progress: region), .completed(stars: 1))
        XCTAssertEqual(config.continueNode(progress: region)?.id, "n1", "Region geschafft: Weiter mit der offenen Nebenmission (P3-5)")
        XCTAssertEqual(try RaceTable.bundled().rank(stars: both.totalStars), 2,
                       "drei Sterne in M1 und M2 bringen Rang II und die erste Talentwahl")
    }

    func testForkOpensBossAfterEitherPath() {
        let config = region()
        let boss = config.nodes[4]
        XCTAssertEqual(config.state(of: boss, progress: progress([("a", 1), ("b", 1)])), .locked(.after(["c1", "c2"])))
        XCTAssertEqual(config.state(of: boss, progress: progress([("a", 1), ("b", 1), ("c1", 2)])), .open)
        XCTAssertEqual(config.state(of: config.nodes[3], progress: progress([("a", 1), ("b", 1)])), .inPreparation)
    }

    func testSideMissionOpensAtStarTotal() {
        let config = region()
        let side = config.nodes[5]
        XCTAssertEqual(config.state(of: side, progress: progress([("a", 3)])), .locked(.stars(4)))
        XCTAssertEqual(config.state(of: side, progress: progress([("a", 3), ("b", 1)])), .open)
    }

    /// P3-5 (D-322, D-324): Beide Nebenmissionen sind gebaut, öffnen über Sterne
    /// und geben ihr Banner erst mit dem Sieg; der Spielstand trägt kein eigenes Feld.
    func testSideMissionsOpenByStarsAndGiveBannerOnWin() throws {
        let config = try CampaignConfig.regionOne()
        let n1 = try XCTUnwrap(config.node("n1")), n2 = try XCTUnwrap(config.node("n2"))
        XCTAssertEqual([n1.banner, n2.banner], ["banner-n1", "banner-n2"])
        let five = progress([("m1", 3), ("m2", 2)])
        XCTAssertEqual(config.state(of: n1, progress: five), .locked(.stars(6)))
        let six = five.recording(stars: 3, for: "m2")
        XCTAssertEqual(config.state(of: n1, progress: six), .open)
        XCTAssertEqual(config.state(of: n2, progress: six), .locked(.stars(15)))
        XCTAssertEqual(config.banners(progress: six), [])
        let won = six.recording(stars: 1, for: "n1")
        XCTAssertEqual(config.state(of: n1, progress: won), .completed(stars: 1))
        XCTAssertEqual(config.banners(progress: won), ["banner-n1"])
        XCTAssertEqual(config.maximumStars, 33, "neun Hauptknoten und zwei Nebenmissionen")
    }

    func testBannerOnlyOnSideMissionAndOnlyOnce() {
        let at = Point(x: 0.5, y: 0.5)
        let nodes: [CampaignNode] = [
            .init(id: "a", kind: .main, position: at, banner: "x"),
            .init(id: "s", kind: .side, position: at, stars: 1, banner: "y"),
            .init(id: "t", kind: .side, position: at, stars: 1, banner: "y"),
        ]
        let rules = CampaignConfig(id: "r", nodes: nodes).issues(loadMission: anyMission).map(\.rule)
        XCTAssertEqual(rules, [.bannerOutsideSide, .duplicateBanner])
    }

    func testContinueNodeIsFirstOpenUnwonInFileOrder() {
        let config = region()
        XCTAssertEqual(config.continueNode(progress: progress([("a", 2)]))?.id, "b")
        XCTAssertEqual(config.continueNode(progress: progress([("a", 2), ("b", 1)]))?.id, "c1")
    }

    func testProgressKeepsBestAndIgnoresLoss() {
        let start = progress([("a", 2)])
        XCTAssertEqual(start.recording(stars: 1, for: "a"), start)
        XCTAssertEqual(start.recording(stars: 0, for: "b"), start)
        XCTAssertEqual(start.recording(stars: 3, for: "a").stars(for: "a"), 3)
        XCTAssertEqual(start.recording(stars: 1, for: "b").totalStars, 3)
    }

    func testValidationFindsEachProblem() {
        let at = Point(x: 0.5, y: 0.5)
        func issues(_ nodes: [CampaignNode]) -> [CampaignIssue.Rule] {
            region(nodes).issues(loadMission: anyMission).map(\.rule)
        }
        XCTAssertEqual(region().issues(loadMission: anyMission), [])
        XCTAssertEqual(issues([.init(id: "a", kind: .main, position: at), .init(id: "a", kind: .main, position: at)]),
                       [.duplicateID])
        XCTAssertEqual(issues([.init(id: "a", kind: .main, position: at),
                               .init(id: "b", kind: .main, position: at, requires: ["x"])]),
                       [.unknownRequirement("x")])
        XCTAssertEqual(issues([.init(id: "a", kind: .main, position: at, requires: ["b"]),
                               .init(id: "b", kind: .main, position: at, requires: ["a"])]),
                       [.noStart, .cycle, .cycle])
        XCTAssertEqual(issues([.init(id: "a", kind: .main, position: Point(x: 1.2, y: 0))]), [.positionOutsideMap])
        XCTAssertEqual(issues([.init(id: "a", kind: .side, position: at, stars: 0)]), [.starsNotPositive])
        let broken = region([.init(id: "a", kind: .main, mission: "fehlt", position: at)])
            .issues(loadMission: { (name: String) throws(ConfigError) -> BalanceConfig in throw .resourceMissing(name) })
        XCTAssertEqual(broken.map(\.rule), [.missionInvalid("Konfiguration fehlt nicht gefunden")])
    }

    func testLoadRejectsInvalidRegion() {
        let json = #"{"id":"x","nodes":[{"id":"a","kind":"main","position":[0.5,0.5],"requires":["a"]}]}"#
        XCTAssertThrowsError(try CampaignConfig.load(from: Data(json.utf8), loadMission: anyMission)) { error in
            guard case CampaignError.invalid = error else { return XCTFail("\(error)") }
        }
    }
}
