import OddlingsCore
import UIKit
import XCTest
@testable import Oddlings

/// Zoom in die Region (W-2, D-570, D-571): Was die Fahrt vorab rechnet, liegt bereit,
/// und die Messung spricht dieselbe Sprache wie die Kampfanzeige.
final class WorldTransitionTests: XCTestCase {
    /// Jede Region der Welt hat ihr fertiges graues Bild, die Fahrt ihre weichen Wolken:
    /// Fehlte eins, rechnete die App wieder in jedem Bild (Rückfall in WorldMapView).
    @MainActor
    func testLockedRegionsAndSoftCloudsAreBaked() throws {
        let world = try WorldConfig.bundled(campaigns: try CampaignConfig.world())
        for region in world.regions {
            let image = try XCTUnwrap(MapImageCache.image(WorldStyle.lockedImage(region.id)), region.id)
            let cgImage = try XCTUnwrap(image.cgImage, region.id)
            XCTAssertNotEqual(cgImage.alphaInfo, .none, "\(region.id): weiche Kante braucht Alpha")
            // Seitenverhältnis wie das um den Rand vergrößerte Regionsrechteck in Weltpunkten.
            let width = Double(region.rect.width), height = Double(region.rect.height)
            let margin = Double(WorldStyle.lockedMargin) * width
            let expected = (width + 2 * margin) / (height / world.aspect + 2 * margin)
            XCTAssertEqual(Double(image.size.width / image.size.height), expected, accuracy: 0.02, region.id)
        }
        for name in WorldStyle.flightCloudsSoft {
            XCTAssertNotNil(MapImageCache.image(name), name)
        }
    }

    /// Das Bild der Regionskarte liegt nach `prepare` entpackt bereit; ein fehlender Name
    /// bleibt ohne Bild und ohne Absturz.
    @MainActor
    func testMapImageCachePreparesInTheBackground() async throws {
        let name = CampaignStyle.mapImage(for: try CampaignConfig.regionOne().id)
        MapImageCache.prepare(name)
        MapImageCache.prepare(name)
        for _ in 0..<200 where !MapImageCache.isReady(name) {
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertTrue(MapImageCache.isReady(name), "entpackt innerhalb von 4 s")
        let image = try XCTUnwrap(MapImageCache.image(name))
        XCTAssertEqual(image.size, try XCTUnwrap(UIImage(named: name)).size, "dasselbe Bild, nur entpackt")

        MapImageCache.prepare("gibt-es-nicht")
        XCTAssertFalse(MapImageCache.isReady("gibt-es-nicht"))
        XCTAssertNil(MapImageCache.image("gibt-es-nicht"))
    }

    /// Zeile für den Test und Tafel am Gerät aus denselben Bildzeiten.
    func testFlightTexts() {
        var stats = FrameStats()
        for _ in 0..<58 { stats.add(1.0 / 60) }
        stats.add(0.030)
        stats.add(0.120)
        XCTAssertEqual(WorldTexts.flightStats("hinein", stats),
                       "hinein: 60 Bilder, \(Int(stats.averageFPS.rounded())) fps, längstes 120 ms, über 25 ms 2, über 50 ms 1")
        XCTAssertEqual(WorldTexts.flightMeter("hinein", stats),
                       "Flug hinein · \(Int(stats.averageFPS.rounded())) fps · Ruckler 1, längstes 120 ms")
    }

    /// Durchflug mit Schärfe (D-572): Die Regionskarte steht vor dem Schnitt ganz in der Welt
    /// und bleibt auf dem Weg heraus, bis die Welt wieder klein ist.
    func testRegionMapIsSharpBeforeTheCut() {
        XCTAssertEqual(WorldFlight.inbound(0).detail, 0)
        XCTAssertEqual(WorldFlight.inbound(WorldStyle.detailStart / WorldStyle.inbound).detail, 0)
        let sharp = (WorldStyle.whitePeak - WorldStyle.detailLead) / WorldStyle.inbound
        XCTAssertEqual(WorldFlight.inbound(sharp).detail, 1, accuracy: 0.0001)
        XCTAssertEqual(WorldFlight.inbound(WorldStyle.whitePeak / WorldStyle.inbound).detail, 1, accuracy: 0.0001)
        XCTAssertEqual(WorldFlight.outbound(0).detail, 1, accuracy: 0.0001)
        XCTAssertEqual(WorldFlight.outbound(1).detail, 0)
        // Die Karte ist scharf, bevor die Welt auf das Doppelte gewachsen ist: Dann wäre das
        // Weltbild schon weich (Befund R5 im Konzept).
        let halfway = WorldFlight.inbound(WorldStyle.detailStart / WorldStyle.inbound)
        XCTAssertLessThan(halfway.zoom, 0.5)
    }

    /// Bogen und Neigung (D-574) stehen an Start und Ziel auf null, sonst wäre der Schnitt
    /// kein Match-Cut; in der Mitte sind sie am stärksten.
    func testArcVanishesAtStartAndTarget() {
        XCTAssertEqual(WorldFlight.arc(0), 0)
        XCTAssertEqual(WorldFlight.arc(1), 0, accuracy: 0.0001)
        XCTAssertEqual(WorldFlight.arc(0.5), 1, accuracy: 0.0001)
        XCTAssertEqual(WorldFlight.arc(-1), 0)
        XCTAssertLessThanOrEqual(WorldStyle.tiltDegrees, 2, "Neigung höchstens 2°, sonst kippt die Welt")
    }

    /// Nachfedern (D-575): Das zu nahe Ziel wächst um den Knoten, der Knoten bleibt stehen.
    func testOvershootKeepsTheArrivalNodeStill() {
        let rect = CGRect(x: -300, y: -120, width: 1600, height: 1000)
        let focus = CGPoint(x: 260, y: 190)
        let near = WorldFlight.overshoot(rect, about: focus, by: WorldStyle.arrivalOvershoot)
        XCTAssertEqual(near.width, rect.width * WorldStyle.arrivalOvershoot, accuracy: 0.001)
        XCTAssertEqual((focus.x - near.minX) / near.width, (focus.x - rect.minX) / rect.width, accuracy: 0.0001)
        XCTAssertEqual((focus.y - near.minY) / near.height, (focus.y - rect.minY) / rect.height, accuracy: 0.0001)
        XCTAssertEqual(WorldFlight.overshoot(rect, about: focus, by: 1), rect)
        XCTAssertGreaterThan(WorldStyle.arrivalOvershoot, 1)
        XCTAssertLessThan(WorldStyle.arrivalOvershoot, 1.06, "ein Federn, kein zweiter Zoom")
    }

    /// Schleier statt Weiß (D-573): Am Schnitt bleibt die Karte sichtbar.
    func testCutIsAVeilNotAWhiteout() {
        XCTAssertGreaterThan(WorldStyle.hazePeak, 0)
        XCTAssertLessThanOrEqual(WorldStyle.hazePeak, 0.35)
        XCTAssertLessThan(WorldStyle.panelArrival, 1.2, "Tafel steht, bevor ein Test oder Spieler tippt")
    }
}
