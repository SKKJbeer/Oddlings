import OddlingsCore
import UIKit
import XCTest
@testable import Oddlings

/// Weltkarte W-1 (D-355 bis D-359): Fahrt als Rechnung und Schirmfolge im Fluss.
final class WorldMapTests: XCTestCase {
    private var directory: URL!
    private var suite: String!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("WorldMapTests-\(UUID().uuidString)")
        suite = "WorldMapTests-\(UUID().uuidString)"
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
        UserDefaults().removePersistentDomain(forName: suite)
    }

    private var memory: WorldMemory { WorldMemory(defaults: UserDefaults(suiteName: suite)!) }

    @MainActor
    private func makeFlow(avatar: Bool = true) throws -> AppFlow {
        let flow = AppFlow(campaigns: try CampaignConfig.world(), store: SaveStore(directory: directory),
                           worldMemory: memory)
        if avatar { XCTAssertTrue(flow.createAvatar(heroID: .brokk)) }
        flow.showMenu()
        return flow
    }

    // MARK: Rechnung der Fahrt

    func testWorldImageIsFittedNeverCropped() {
        let wide = WorldFlight.imageRect(in: CGSize(width: 932, height: 430), aspect: 1.6)
        XCTAssertEqual(wide.height, 430, accuracy: 0.01)
        XCTAssertEqual(wide.width, 688, accuracy: 0.01)
        XCTAssertEqual(wide.midX, 466, accuracy: 0.01, "mittig")
        let tall = WorldFlight.imageRect(in: CGSize(width: 1024, height: 768), aspect: 1.6)
        XCTAssertEqual(tall.width, 1024, accuracy: 0.01)
        XCTAssertEqual(tall.minY, (768 - 640) / 2, accuracy: 0.01)
    }

    /// Match-Cut (D-345): Am Ende der Fahrt liegt die Region genau dort, wo die
    /// Regionskarte gezeichnet wird; seit D-472 randlos, um den gewählten Knoten gelegt.
    func testCameraLandsRegionOnTheRegionMap() throws {
        let size = CGSize(width: 932, height: 430)
        let image = WorldFlight.imageRect(in: size, aspect: WorldStyle.aspect)
        let campaigns = try CampaignConfig.world()
        let world = try WorldConfig.bundled(campaigns: campaigns)
        let region = WorldFlight.rect(try XCTUnwrap(world.region("r1")).rect, in: image)
        let focus = campaigns[0].nodes[3].position
        let target = WorldFlight.target(in: size, leading: 59, trailing: 59, focus: focus)
        let camera = CampaignMapView.camera(size: size, leading: 59, trailing: 59)
        XCTAssertEqual(target, camera.rect(origin: camera.centered(on: focus)), "dieselbe Rechnung wie die Regionskarte")
        let fly = WorldFlight.Camera.onto(region, target)
        let topLeft = fly.apply(CGPoint(x: region.minX, y: region.minY))
        let bottomRight = fly.apply(CGPoint(x: region.maxX, y: region.maxY))
        XCTAssertEqual(topLeft.x, target.minX, accuracy: 0.5)
        XCTAssertEqual(topLeft.y, target.minY, accuracy: 0.5)
        XCTAssertEqual(bottomRight.x, target.maxX, accuracy: 0.5)
        XCTAssertEqual(bottomRight.y, target.maxY, accuracy: 0.5, "gleiches Seitenverhältnis, kein Verzerren")
    }

    func testCameraBlendStartsAtWorldEndsAtTargetAndKeepsItsPivot() {
        let target = WorldFlight.Camera(scale: 4, offset: CGSize(width: -300, height: -600))
        XCTAssertEqual(WorldFlight.Camera.identity.blended(with: target, 0), .identity)
        let end = WorldFlight.Camera.identity.blended(with: target, 1)
        XCTAssertEqual(end.scale, 4, accuracy: 0.0001)
        XCTAssertEqual(end.offset.width, -300, accuracy: 0.0001)
        // Der Fixpunkt der Vergrößerung steht während der ganzen Fahrt still.
        let pivot = CGPoint(x: 100, y: 200)
        for t in stride(from: 0.1, through: 0.9, by: 0.2) {
            let mid = WorldFlight.Camera.identity.blended(with: target, CGFloat(t))
            XCTAssertEqual(mid.apply(pivot).x, pivot.x, accuracy: 0.001)
            XCTAssertEqual(mid.apply(pivot).y, pivot.y, accuracy: 0.001)
        }
    }

    /// Tabelle 3.3: Erst ruht das Bild, dann fährt die Kamera, am Schnitt ist alles weiß.
    func testInboundTimeline() {
        let start = WorldFlight.inbound(0)
        XCTAssertEqual(start, WorldFlight.Frame(zoom: 0, clouds: 0, white: 0))
        XCTAssertEqual(WorldFlight.inbound(0.1 / WorldStyle.inbound).zoom, 0, "die Region hebt sich erst, dann fährt die Kamera")
        let middle = WorldFlight.inbound(0.6 / WorldStyle.inbound)
        XCTAssertGreaterThan(middle.zoom, 0.5)
        XCTAssertEqual(middle.white, 0, "noch keine Wolke vor der Kamera")
        let cut = WorldFlight.inbound(WorldStyle.whitePeak / WorldStyle.inbound)
        XCTAssertEqual(cut.zoom, 1, accuracy: 0.0001)
        XCTAssertEqual(cut.white, 1, accuracy: 0.0001)
        XCTAssertLessThan(WorldStyle.whitePeak, WorldStyle.inbound)
    }

    func testOutboundIsFasterAndEndsOnTheWorld() {
        XCTAssertLessThan(WorldStyle.outbound, WorldStyle.inbound)
        let start = WorldFlight.outbound(0)
        XCTAssertEqual(start.zoom, 1, accuracy: 0.0001)
        XCTAssertEqual(start.white, 1, accuracy: 0.0001)
        XCTAssertEqual(WorldFlight.outbound(1), WorldFlight.Frame(zoom: 0, clouds: 0, white: 0))
    }

    /// Konzept 3.4: erst der Weg, dann die Wolken, dann der Titel, und er geht wieder.
    func testRevealPhasesFollowEachOther() {
        let early = WorldFlight.reveal(at: 1.0)
        XCTAssertGreaterThan(early.road, 0)
        XCTAssertEqual(early.clouds, 0)
        let clouds = WorldFlight.reveal(at: 2.2)
        XCTAssertEqual(clouds.road, 1, accuracy: 0.0001)
        XCTAssertGreaterThan(clouds.clouds, 0)
        XCTAssertEqual(clouds.title, 0)
        XCTAssertEqual(WorldFlight.reveal(at: 3.0).title, 1, accuracy: 0.0001)
        XCTAssertEqual(WorldFlight.reveal(at: WorldStyle.reveal).title, 0, accuracy: 0.0001)
    }

    // MARK: Schirmfolge

    @MainActor
    func testPlayLeadsToWorldAndRegionOneIntoTheMap() throws {
        let flow = try makeFlow()
        flow.showWorld()
        XCTAssertEqual(flow.screen, .world)
        let world = try XCTUnwrap(flow.world)
        XCTAssertEqual(flow.worldState(world.regions[0]), .open(stars: 0, maximum: flow.campaign.maximumStars))
        XCTAssertFalse(flow.enterRegion("r2"), "der Eisengipfel liegt noch unter Wolken")
        XCTAssertEqual(flow.screen, .world)
        XCTAssertTrue(flow.enterRegion("r1"))
        XCTAssertEqual(flow.screen, .map)
        XCTAssertTrue(flow.mapArrival, "die Regionskarte tritt aus der Wolke")
        flow.finishMapArrival()
        XCTAssertFalse(flow.mapArrival)
        flow.leaveRegion()
        XCTAssertEqual(flow.screen, .world)
        XCTAssertEqual(flow.worldEntry, "r1", "die Weltkarte fliegt aus dem Flüsterwald heraus")
        flow.finishWorldEntry()
        XCTAssertNil(flow.worldEntry)
    }

    @MainActor
    func testWithoutAvatarPlayStillBuildsTheHeroFirst() throws {
        let flow = try makeFlow(avatar: false)
        flow.showWorld()
        XCTAssertEqual(flow.screen, .setup)
        XCTAssertFalse(flow.enterRegion("r1"))
    }

    /// Konzept 3.4, Schritt 1: Nach dem Moorkönig führt „Zurück“ auf die Welt, und
    /// die Wolken über dem Eisengipfel reißen genau einmal auf.
    @MainActor
    func testBossWinOpensEisengipfelOnce() throws {
        let flow = try makeFlow()
        flow.leaveBattle()
        XCTAssertEqual(flow.screen, .map, "ohne Bosssieg zurück auf die Regionskarte")
        XCTAssertNil(flow.pendingReveal)
        flow.seedStarsForTests(1, on: "m7")
        XCTAssertEqual(flow.pendingReveal, "r2")
        flow.selectedNode = "m7"
        flow.leaveBattle()
        XCTAssertEqual(flow.screen, .world)
        XCTAssertEqual(flow.worldEntry, "r1")
        let world = try XCTUnwrap(flow.world)
        XCTAssertEqual(flow.worldState(world.regions[1]), .open(stars: 0, maximum: flow.campaigns[1].maximumStars),
                       "seit 0.70.0 steht hinter den Wolken die Regionskarte (D-367)")
        flow.markRevealed("r2")
        XCTAssertNil(flow.pendingReveal)
        let again = AppFlow(campaigns: flow.campaigns, store: SaveStore(directory: directory), worldMemory: memory)
        XCTAssertNil(again.pendingReveal, "gemerkt über den Neustart")
        again.leaveBattle()
        XCTAssertEqual(again.screen, .map)
    }

    @MainActor
    func testWorldStarsSumTheBuiltRegions() throws {
        let flow = try makeFlow()
        flow.seedStarsForTests(3, on: "m1")
        XCTAssertEqual(flow.worldStars.earned, 3)
        XCTAssertEqual(flow.worldStars.maximum, flow.campaigns.maximumStars, "beide gebauten Regionen")
    }

    func testMemoryReadsOnlyStringsAndResets() {
        let defaults = UserDefaults(suiteName: suite)!
        defaults.set(["r2", 7, "r3"], forKey: WorldMemory.key)
        let memory = WorldMemory(defaults: defaults)
        XCTAssertEqual(memory.seen, ["r2", "r3"])
        memory.markSeen("r2")
        XCTAssertEqual(memory.seen, ["r2", "r3"], "nichts doppelt")
        memory.reset()
        XCTAssertEqual(memory.seen, [])
        defaults.set("kaputt", forKey: WorldMemory.key)
        XCTAssertEqual(memory.seen, [])
    }

    func testEveryRegionHasNameBossAndTeaser() throws {
        let world = try WorldConfig.bundled(campaigns: try CampaignConfig.world())
        for region in world.regions {
            XCTAssertNotEqual(WorldTexts.name(region.id), region.id)
            XCTAssertFalse(WorldTexts.boss(region.id).isEmpty)
            XCTAssertFalse(WorldTexts.teaser(region.id).isEmpty)
        }
        XCTAssertEqual(WorldTexts.lock(.after("r1")), "Nach dem Sieg über den Moorkönig")
        XCTAssertEqual(WorldTexts.accessibilityValue(.comingSoon), "bald")
    }

    func testWorldArtIsInTheCatalog() {
        XCTAssertNotNil(UIImage(named: WorldStyle.image))
        for cloud in WorldStyle.clouds { XCTAssertNotNil(UIImage(named: cloud), cloud) }
    }
}
