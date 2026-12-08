import XCTest
@testable import OddlingsCore
@testable import OddlingsLab

/// R2-B Teil 2 (D-375 bis D-381): Mission 2-2 „Krähenschlucht“ mit den ersten Schattenfliegern.
final class CrowGorgeTests: XCTestCase {
    private func mission() throws -> BalanceConfig { try BalanceConfig.bundledMission(named: "mission-2-2") }

    /// Schnittpunkt der Strecke a–b mit der Strecke c–d, sonst nil.
    private func crossing(_ a: Point, _ b: Point, _ c: Point, _ d: Point) -> Point? {
        let r = Point(x: b.x - a.x, y: b.y - a.y), s = Point(x: d.x - c.x, y: d.y - c.y)
        let denominator = r.x * s.y - r.y * s.x
        guard denominator != 0 else { return nil }
        let t = ((c.x - a.x) * s.y - (c.y - a.y) * s.x) / denominator
        let u = ((c.x - a.x) * r.y - (c.y - a.y) * r.x) / denominator
        guard (0...1).contains(t), (0...1).contains(u) else { return nil }
        return Point(x: a.x + t * r.x, y: a.y + t * r.y)
    }

    func testMissionLoadsWithOneGroundAndOneAirRoute() throws {
        let config = try mission()
        XCTAssertTrue(config.issues().isEmpty, "\(config.issues())")
        XCTAssertEqual(config.map.groundPaths.count, 1)
        XCTAssertEqual(config.map.airPaths?.count, 1)
        XCTAssertEqual(config.map.fortressSkin, "snow")
        XCTAssertEqual(config.enemies[.shadowFlyer]?.flying, true)
        XCTAssertEqual(config.towers[.watch]?.hitsAir, true, "D-379")
        XCTAssertEqual(config.towers[.lightning]?.hitsAir, true)
        XCTAssertNil(config.towers[.spore]?.hitsAir)
    }

    /// D-376: Die Fluglinie kreuzt den Bodenweg dreimal, und an jeder Kreuzung liegt eine Insel
    /// in Reichweite eines Wachturms.
    func testAirLineCrossesTheGroundPathThreeTimesNextToAnIsland() throws {
        let config = try mission()
        let ground = config.map.path, air = try XCTUnwrap(config.map.airPaths?.first)
        let range = try XCTUnwrap(config.towers[.watch]?.range)
        var crossings: [Point] = []
        for (a, b) in zip(air, air.dropFirst()) {
            for (c, d) in zip(ground, ground.dropFirst()) {
                // Am Tor treffen sich alle Linien; das ist keine Kreuzung.
                if let point = crossing(a, b, c, d), hypot(point.x - air[air.count - 1].x, point.y - air[air.count - 1].y) > 1 {
                    crossings.append(point)
                }
            }
        }
        XCTAssertEqual(crossings.count, 3, "Westkante, Ostkante, Oberhang")
        let cells = (config.map.zones ?? []).flatMap(\.cells)
        for point in crossings {
            XCTAssertTrue(cells.contains { hypot($0.center.x - point.x, $0.center.y - point.y) <= range },
                          "Insel an der Kreuzung \(point)")
        }
    }

    /// D-377: In der Schlucht zwischen den beiden Kanten liegt keine Insel, über die ganze Höhe.
    func testNoIslandInTheGorge() throws {
        let config = try mission()
        let runs = zip(config.map.path, config.map.path.dropFirst()).filter { $0.0.x == $0.1.x }.map(\.0.x)
        let west = try XCTUnwrap(runs.first), east = try XCTUnwrap(runs.dropFirst().first)
        for zone in config.map.zones ?? [] {
            for cell in zone.cells {
                let inGorge = cell.center.x > west && cell.center.x < east
                XCTAssertFalse(inGorge, "\(zone.id) \(cell) liegt in der Schlucht")
            }
        }
    }

    /// D-378: Flieger zuerst in Welle 3, dort allein mit Bodengegnern erst später; danach gemischt.
    func testFlyersArriveInWaveThreeFirstAndOnlyOnTheAirLine() throws {
        let config = try mission()
        let airRoute = config.map.groundPaths.count
        let first = try XCTUnwrap(config.waves.firstIndex { $0.groups.contains { $0.enemy == .shadowFlyer } })
        XCTAssertEqual(first, 2, "Welle 3")
        let opening = config.waves[first].groups
        XCTAssertEqual(opening.first?.enemy, .shadowFlyer, "die Welle beginnt mit Fliegern allein")
        for wave in config.waves {
            for group in wave.groups {
                if group.enemy == .shadowFlyer { XCTAssertEqual(group.path, airRoute, "Flieger nur auf der Fluglinie") }
                else { XCTAssertLessThan(group.path ?? 0, airRoute, "Bodengegner nur am Boden") }
            }
        }
        XCTAssertGreaterThanOrEqual(config.waves[first...].filter { $0.groups.contains { $0.enemy == .shadowFlyer } }.count, 5)
    }

    /// D-380: Die Mission verlangt die Mischung: Ohne Luftabwehr am Boden verliert man.
    func testSporeOnlyLosesOnFirstPlay() throws {
        let play = try XCTUnwrap(FirstPlay.all(races: [.dwarves]).first { $0.node == "2-2" })
        let sim = Simulation(config: play.greedyConfig)
        let order = Array(repeating: StrategyStep.build(.spore), count: LabConfig.standard.monocultureSteps)
        XCTAssertLessThan(sim.reserve(order, castsAbility: true, lab: .standard), 1, "Sporen treffen keine Flieger")
    }
}
