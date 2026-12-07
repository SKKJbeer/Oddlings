import OddlingsCore
import UIKit
import XCTest
@testable import Oddlings

/// R2-B Teil 1 (D-367, D-374): mehrere Regionen im Ablauf.
@MainActor
final class RegionTwoAppTests: XCTestCase {
    private var directory: URL!
    private var suite: String!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("RegionTwoAppTests-\(UUID().uuidString)")
        suite = "RegionTwoAppTests-\(UUID().uuidString)"
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
        UserDefaults().removePersistentDomain(forName: suite)
    }

    private func makeFlow() throws -> AppFlow {
        let flow = AppFlow(campaigns: try CampaignConfig.world(), store: SaveStore(directory: directory),
                           worldMemory: WorldMemory(defaults: UserDefaults(suiteName: suite)!))
        XCTAssertTrue(flow.createAvatar(heroID: .brokk))
        flow.showMenu()
        return flow
    }

    func testEnteringEisengipfelSelectsPassFoot() throws {
        let flow = try makeFlow()
        XCTAssertFalse(flow.enterRegion("r2"), "vor dem Moorkönig gesperrt")
        flow.seedStarsForTests(3, on: "m7")
        XCTAssertTrue(flow.enterRegion("r2"))
        XCTAssertEqual(flow.selectedNode, "2-1")
        XCTAssertEqual(flow.campaign.id, "region-02")
        XCTAssertEqual(flow.currentRegion, "r2")
        XCTAssertEqual(flow.regionNumber, 2)
    }

    func testHeaderStarsCountOnlyTheShownRegion() throws {
        let flow = try makeFlow()
        flow.seedStarsForTests(3, on: "m1")
        flow.seedStarsForTests(3, on: "m7")
        XCTAssertTrue(flow.enterRegion("r2"))
        let stars = flow.regionStars
        XCTAssertEqual(stars.earned, 0, "Sterne aus Region 1 zählen nicht im Eisengipfel")
        XCTAssertEqual(stars.maximum, try CampaignConfig.world()[1].maximumStars)
        XCTAssertEqual(flow.worldStars.earned, 6)
    }

    func testStartInLockedRegionDoesNothing() throws {
        let flow = try makeFlow()
        flow.start("2-1")
        XCTAssertEqual(flow.screen, .menu, "Region 2 ist noch nicht betretbar")
        flow.seedStarsForTests(3, on: "m7")
        flow.start("2-1")
        XCTAssertEqual(flow.screen, .battle(node: "2-1"))
        XCTAssertNotNil(flow.mission(for: "2-1"))
        flow.showMenu()
        flow.start("2-2")
        XCTAssertEqual(flow.screen, .menu, "2-2 ist in Arbeit")
    }

    func testEveryRegionHasItsOwnMapImage() throws {
        for campaign in try CampaignConfig.world() {
            let name = CampaignStyle.mapImage(for: campaign.id)
            XCTAssertNotNil(UIImage(named: name), name)
        }
        XCTAssertEqual(CampaignStyle.mapImage(for: "region-02"), "map_region02")
    }

    /// D-372: Der Passfuß hat die verschneite Torburg; ohne Gestalt bleibt die gewöhnliche.
    func testPassFootUsesSnowFortress() throws {
        let config = try BalanceConfig.bundledMission(named: "mission-2-1")
        XCTAssertEqual(BattleSprites.fortressName(skin: config.map.fortressSkin), "fortress_snow")
        XCTAssertEqual(BattleSprites.fortressName(skin: nil), BattleSprites.fortressName)
        XCTAssertEqual(BattleSprites.fortressName(skin: "fehlt"), BattleSprites.fortressName, "ohne Bild die gewöhnliche")
        XCTAssertEqual(BattleSprites.fortress(field: 40, skin: "snow")?.texture?.size(),
                       BattleSprites.fortress(field: 40)?.texture?.size(), "gleiches Quadrat, gleicher Fuß")
    }
}
