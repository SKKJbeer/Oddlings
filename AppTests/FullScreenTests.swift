import OddlingsCore
import XCTest
@testable import Oddlings

/// V-1 Ganzer Bildschirm (D-470 bis D-473): Auf jedem iPhone quer reicht jedes Bild
/// bis an jeden Rand, ohne Balken, und alles Bedienbare bleibt sichtbar. Rein
/// gerechnet, damit jedes Format geprüft wird, nicht nur das Gerät der CI.
final class FullScreenTests: XCTestCase {
    /// iPhone quer in Punkten mit der sicheren Fläche links und rechts.
    struct Format {
        let name: String
        let size: CGSize
        let side: CGFloat
    }

    static let formats = [
        Format(name: "iPhone SE", size: CGSize(width: 667, height: 375), side: 0),
        Format(name: "iPhone 15", size: CGSize(width: 852, height: 393), side: 59),
        Format(name: "iPhone 15 Pro Max", size: CGSize(width: 932, height: 430), side: 59),
        Format(name: "iPhone 16 Pro", size: CGSize(width: 874, height: 402), side: 62),
        Format(name: "iPhone 17 Pro Max", size: CGSize(width: 956, height: 440), side: 62),
    ]

    // MARK: Weltkarte (D-470)

    func testWorldSeaCoversEveryIPhoneWithoutBars() {
        for format in Self.formats {
            let image = WorldFlight.imageRect(in: format.size, aspect: WorldStyle.aspect)
            let canvas = WorldFlight.canvasRect(around: image, canvasAspect: WorldStyle.canvasAspect)
            XCTAssertLessThanOrEqual(canvas.minX, 0, format.name)
            XCTAssertGreaterThanOrEqual(canvas.maxX, format.size.width, format.name)
            XCTAssertLessThanOrEqual(canvas.minY, 0, format.name)
            XCTAssertGreaterThanOrEqual(canvas.maxY, format.size.height, format.name)
            XCTAssertTrue(CGRect(origin: .zero, size: format.size).insetBy(dx: -0.5, dy: -0.5).contains(image),
                          "\(format.name): das Weltbild bleibt ganz zu sehen")
        }
    }

    func testWorldSeaImageMatchesItsCanvas() throws {
        let sea = try XCTUnwrap(UIImage(named: WorldStyle.seaImage), "map_world_sea im Katalog")
        XCTAssertEqual(sea.size.width / sea.size.height, WorldStyle.canvasAspect, accuracy: 0.01)
    }

    // MARK: Regionskarte (D-472)

    private func camera(_ format: Format) -> RegionCamera {
        CampaignMapView.camera(size: format.size, leading: format.side, trailing: format.side)
    }

    /// Das Bild deckt den Schirm: oben, unten und bis an die Tafel. Links höchstens die
    /// sichere Fläche frei, dort setzt sich die Karte gespiegelt fort.
    func testRegionMapCoversTheScreenWhereverItIsDragged() throws {
        for format in Self.formats {
            let camera = camera(format)
            let corners = [CGPoint(x: -10_000, y: -10_000), CGPoint(x: 10_000, y: 10_000),
                           CGPoint(x: -10_000, y: 10_000), CGPoint(x: 10_000, y: -10_000), .zero]
            for corner in corners {
                let rect = camera.rect(origin: corner)
                XCTAssertLessThanOrEqual(rect.minX, format.side + 0.5, "\(format.name) \(corner)")
                XCTAssertGreaterThanOrEqual(rect.maxX, format.size.width - camera.panel - 0.5, "\(format.name) \(corner)")
                XCTAssertLessThanOrEqual(rect.minY, 0.5, "\(format.name) \(corner)")
                XCTAssertGreaterThanOrEqual(rect.maxY, format.size.height - 0.5, "\(format.name) \(corner)")
                XCTAssertEqual(rect.width / rect.height, CampaignStyle.mapAspect, accuracy: 0.001, "nie verzerrt")
            }
        }
    }

    /// Jeder Knoten jeder Region lässt sich in die freie Fläche holen: beim Öffnen auf
    /// ihn gelegt steht er ganz links der Tafel und neben der Dynamic Island.
    func testEveryNodeOpensFullyVisibleBesideThePanel() throws {
        for format in Self.formats {
            let camera = camera(format)
            for campaign in try CampaignConfig.world() {
                for node in campaign.nodes {
                    let origin = camera.centered(on: node.position)
                    let at = camera.point(node.position, origin: origin)
                    let room = camera.free.insetBy(dx: CampaignStyle.bossNode / 2, dy: CampaignStyle.bossNode / 2)
                    XCTAssertTrue(room.contains(at), "\(format.name) \(campaign.id) \(node.id) liegt bei \(at), frei ist \(room)")
                }
            }
        }
    }

    /// Ein Tippen auf einen sichtbaren Knoten zieht die Karte nicht weg; einer nah an
    /// der Tafel rückt gerade so weit herein, dass er frei steht.
    func testRevealMovesOnlyAsFarAsNeeded() throws {
        let camera = camera(Self.formats[1])
        let nodes = try CampaignConfig.world()[0].nodes
        let first = try XCTUnwrap(nodes.first)
        let origin = camera.centered(on: first.position)
        XCTAssertEqual(camera.revealing(first.position, from: origin, margin: CampaignStyle.revealMargin), origin)
        let farthest = try XCTUnwrap(nodes.max { $0.position.x < $1.position.x })
        let moved = camera.revealing(farthest.position, from: origin, margin: CampaignStyle.revealMargin)
        XCTAssertLessThan(moved.x, origin.x, "die Karte gleitet nach links")
        let at = camera.point(farthest.position, origin: moved)
        XCTAssertLessThanOrEqual(at.x, camera.free.maxX - CampaignStyle.revealMargin + 0.5)
    }

    // MARK: Kampfplatz

    /// Der gemalte Boden jeder Mission reicht auf jedem iPhone bis an jeden Rand
    /// (Überstand `groundMargin`, D-180); Mission 1 prüft `BattleSpritesTests` dazu
    /// auf dem iPad.
    @MainActor
    func testEveryBattlefieldCoversEveryIPhone() throws {
        let missions = Set(try CampaignConfig.world().flatMap { $0.nodes.compactMap(\.mission) })
        XCTAssertFalse(missions.isEmpty)
        for name in missions.sorted() {
            let config = try BalanceConfig.bundledMission(named: name)
            let map = BattleModel(config: config, seed: 1, autoplay: false).sim.map
            for format in Self.formats {
                let layout = BoardLayout.battle(size: format.size, map: map)
                let ground = try XCTUnwrap(BattleSprites.ground(missionID: config.mission.id, layout: layout), name)
                XCTAssertLessThanOrEqual(ground.frame.minX, 0.5, "\(name) \(format.name)")
                XCTAssertLessThanOrEqual(ground.frame.minY, 0.5, "\(name) \(format.name)")
                XCTAssertGreaterThanOrEqual(ground.frame.maxX, format.size.width - 0.5, "\(name) \(format.name)")
                XCTAssertGreaterThanOrEqual(ground.frame.maxY, format.size.height - 0.5, "\(name) \(format.name)")
            }
        }
    }

    func testPanelKeepsItsWidthAndAddsTheSafeArea() {
        XCTAssertEqual(camera(Self.formats[0]).panel, CampaignStyle.panelWidth)
        XCTAssertEqual(camera(Self.formats[1]).panel, CampaignStyle.panelWidth + 59)
    }
}
