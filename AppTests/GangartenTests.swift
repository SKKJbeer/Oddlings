import OddlingsCore
import SpriteKit
import XCTest
@testable import Oddlings

/// Gegner gehen auf dem Boden (G-1, D-550 bis D-555): Schritt aus der Messung der
/// Grafikkette, Takt passend zur Figur, kein Hüpfen über der Straße, Kontaktschatten
/// unter jedem Läufer, nicht unter dem Flieger.
@MainActor
final class GangartenTests: XCTestCase {
    func testParseKeepsKnownKindsWithPositiveWay() throws {
        let json = #"{"raider": {"schritt": 0.09, "weg": 0.14}, "shadowFlyer": {"weg": 0.18},"#
            + #" "brute": {"weg": 0}, "dragon": {"weg": 0.2}, "runner": {"schritt": -1, "weg": 0.2}}"#
        let table = Gangarten.parse(Data(json.utf8))
        XCTAssertEqual(table[.raider], Gangart(schritt: 0.09, weg: 0.14))
        XCTAssertEqual(table[.shadowFlyer], Gangart(schritt: nil, weg: 0.18))
        XCTAssertEqual(table[.runner], Gangart(schritt: nil, weg: 0.2), "ungültige Messung fällt weg, der Weg bleibt")
        XCTAssertNil(table[.brute])
        XCTAssertEqual(table.count, 3)
        XCTAssertEqual(try XCTUnwrap(table[.raider]?.gleiten), 1 - 0.09 / 0.14, accuracy: 1e-9)
    }

    /// Jeder Gegner mit Laufbildern hat eine Gangart; jede 3D-Figur eine gemessene
    /// Schrittlänge, und die App schaltet nie früher weiter, als der Fuß kommt.
    func testEveryAnimatedEnemyHasAMeasuredGait() throws {
        for kind in EnemyKind.allCases where !BattleSprites.frames(kind, .walk).isEmpty {
            let gait = try XCTUnwrap(Gangarten.table[kind], "\(kind) fehlt in gangarten.json")
            if kind != .shadowFlyer && kind != .shieldBearer {
                let schritt = try XCTUnwrap(gait.schritt, "\(kind): 3D-Figur ohne Messung")
                XCTAssertGreaterThanOrEqual(gait.weg, schritt, "\(kind) liefe schneller als seine Füße")
                // Bis 0.90 glitt der Fuß des Plünderers 62 % der Strecke; jetzt höchstens 80 %
                // bei den kurzbeinigsten Figuren, der Plünderer selbst unter 40 %.
                XCTAssertLessThanOrEqual(try XCTUnwrap(gait.gleiten), 0.8, "\(kind)")
            }
        }
        XCTAssertLessThan(try XCTUnwrap(Gangarten.table[.raider]?.gleiten), 0.4)
    }

    /// Der Takt passt in jeder Mission zur Figur: nicht unter 1,5 Schritten je
    /// Sekunde (sähe nach Gleiten aus), nicht über 12 (Flimmern).
    func testCadenceStaysPlausibleInEveryMission() throws {
        var checked = 0
        for mission in try CampaignConfig.world().flatMap(\.nodes).compactMap(\.mission) {
            let config = try BalanceConfig.bundledMission(named: mission)
            for (kind, enemy) in config.enemies.sorted(by: { $0.key.rawValue < $1.key.rawValue })
            where Gangarten.table[kind] != nil {
                let steps = enemy.speed / Gangarten.weg(kind)
                XCTAssertGreaterThanOrEqual(steps, 1.5, "\(mission) \(kind)")
                XCTAssertLessThanOrEqual(steps, 12, "\(mission) \(kind)")
                checked += 1
            }
        }
        XCTAssertGreaterThan(checked, 20)
    }

    /// Mit Laufbildern hebt sich die Figur nicht mehr als Ganzes (das hob auch den
    /// stehenden Fuß an); nur Flitzer und Sporling rennen mit kurzer Flugphase.
    func testFramedGaitKeepsTheStandingFootOnTheGround() {
        for kind in EnemyKind.allCases {
            let gait = FxStyle.framedGait(kind)
            XCTAssertEqual(gait.stride, Gangarten.weg(kind), "\(kind)")
            XCTAssertEqual(gait.lean, 0, "\(kind)")
            if kind == .runner || kind == .sporeling {
                XCTAssertGreaterThan(gait.hop, 0, "\(kind)")
                XCTAssertLessThanOrEqual(gait.hop, 0.04, "\(kind)")
            } else {
                XCTAssertEqual(gait.hop, 0, "\(kind)")
                XCTAssertEqual(gait.shadowPulse, 0, "\(kind)")
                for distance in stride(from: 0.0, through: 1.0, by: 0.05) {
                    let pose = FxMath.pose(distance: distance, phase: 0.3, gait: gait)
                    XCTAssertEqual(pose.lift, 0, "\(kind)")
                    XCTAssertEqual(pose.shadow, 1, "\(kind): der Schatten atmet nur in der Flugphase")
                }
            }
        }
    }

    /// Kontaktschatten (D-555) unter jedem Läufer, dunkler und enger als der weiche
    /// Schatten; der Flieger hat keinen, er berührt den Boden nicht.
    func testWalkersHaveAContactShadowFlyersDoNot() {
        let field: CGFloat = 40
        let walker = EnemyNode(enemy: Enemy(id: 1, kind: .raider, hp: 70, maxHP: 70, distance: 1), field: field)
        let flyer = EnemyNode(enemy: Enemy(id: 2, kind: .shadowFlyer, hp: 60, maxHP: 60, distance: 1),
                              field: field, flying: true)
        XCTAssertTrue(walker.hasContactShadow)
        XCTAssertFalse(flyer.hasContactShadow)
        XCTAssertGreaterThan(walker.contactShadow.alpha, walker.shadow.alpha)
        XCTAssertLessThan(walker.contactShadow.size.width, walker.shadow.size.width)
    }
}
