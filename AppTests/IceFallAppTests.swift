import OddlingsCore
import XCTest
import UIKit
@testable import Oddlings

/// Mission 2-6a „Eisbruch“ (R2-D Teil 3, D-430 bis D-434): Der Zettel nennt den Südeingang, sobald er
/// dazukommt, und die Lawine in ihrer Welle; Bild und Licht von 2-6a.
@MainActor
final class IceFallAppTests: XCTestCase {
    private func config() throws -> BalanceConfig { try BalanceConfig.bundledMission(named: "mission-2-6a") }

    func testForecastNamesTheSouthEntranceFromWaveThree() throws {
        let config = try config()
        let second = try XCTUnwrap(WaveForecast(waves: config.waves, index: 1, map: config.map))
        XCTAssertFalse(BattleTexts.forecast(second).contains("von Süden"), BattleTexts.forecast(second))
        let third = try XCTUnwrap(WaveForecast(waves: config.waves, index: 2, map: config.map))
        XCTAssertTrue(BattleTexts.forecast(third).contains("von Süden"), BattleTexts.forecast(third))
    }

    func testForecastWarnsInTheAvalancheWave() throws {
        let config = try config()
        let wave = try XCTUnwrap(config.map.avalanche?.wave)
        let forecast = try XCTUnwrap(WaveForecast(waves: config.waves, index: wave - 1, map: config.map))
        XCTAssertTrue(BattleTexts.forecast(forecast).contains(BattleTexts.avalancheWarning))
    }

    func testPictureAndLight() throws {
        XCTAssertEqual(BattleSprites.groundName(missionID: "mission-2-6a"), "map_mission26a_ground")
        XCTAssertNotNil(UIImage(named: "map_mission26a_ground"), "Kampfplatz 2-6a im Bündel")
        XCTAssertNotNil(BattlefieldLight.color(missionID: "mission-2-6a"), "Licht 2-6a")
    }
}
