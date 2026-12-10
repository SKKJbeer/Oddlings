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
}
