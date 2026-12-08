import OddlingsCore
import XCTest
import UIKit
@testable import Oddlings

/// Mission 2-6b „Schmiedeherz“ (R2-D Teil 4, D-435 bis D-439): Der Zettel nennt Hexen und
/// Schildträger in derselben Welle; Bild und Licht von 2-6b.
@MainActor
final class ForgeHeartAppTests: XCTestCase {
    private func config() throws -> BalanceConfig { try BalanceConfig.bundledMission(named: "mission-2-6b") }

    func testForecastNamesWitchesAndShieldBearersTogether() throws {
        let config = try config()
        let index = try XCTUnwrap(config.waves.firstIndex { wave in
            wave.groups.contains { $0.enemy == .witch } && wave.groups.contains { $0.enemy == .shieldBearer }
        })
        let forecast = try XCTUnwrap(WaveForecast(waves: config.waves, index: index, map: config.map))
        let text = BattleTexts.forecast(forecast)
        XCTAssertTrue(text.contains("Moorhexe"), text)
        XCTAssertTrue(text.contains("Schildträger"), text)
    }

    func testPictureAndLight() throws {
        XCTAssertEqual(BattleSprites.groundName(missionID: "mission-2-6b"), "map_mission26b_ground")
        XCTAssertNotNil(UIImage(named: "map_mission26b_ground"), "Kampfplatz 2-6b im Bündel")
        XCTAssertNotNil(BattlefieldLight.color(missionID: "mission-2-6b"), "Licht 2-6b")
    }
}
