import Testing
@testable import OddlingsCore

/// Review 2, R2-2 (D-212): Jede Mission der Region baut nur auf Inseln, wie
/// Mission 1 (D-141). Vorher war in M2 bis M7 jede Zelle mit Abstand Bauland,
/// auch (0, 0): Der Turm stand halb unter dem Lebensschild der Kopfleiste.
@Suite("Bauinseln der Region")
struct RegionZoneTests {
    // Wächst mit jedem Paar Missionen, das seinen Diorama-Boden bekommt (R2-2, D-210).
    static let missions = ["mission-02", "mission-03", "mission-04", "mission-05a", "mission-05b", "mission-06a", "mission-06b", "mission-07",
                           "mission-n1", "mission-n2"]

    /// Die Schilder der Kopfleiste decken Zeile 0 links bis x = 6 und rechts ab
    /// x = 12 (gemessen an `d-130-vergleich.png`, Review 2, U4). Dazwischen
    /// liegt nur der Welle-Knopf, und der weicht einem Turm aus.
    static func underTopBar(_ cell: Cell) -> Bool {
        cell.y == 0 && (cell.x <= 6 || cell.x >= 12)
    }

    @Test("Jede Mission hat 5 bis 8 Inseln", arguments: missions)
    func zoneCount(name: String) throws {
        let map = MissionMap(config: try BalanceConfig.bundledMission(named: name).map)
        #expect((5...8).contains(map.zones.count), "\(name): \(map.zones.count)")
        #expect(map.buildableCells.count == map.zones.reduce(0) { $0 + $1.cells.count })
    }

    @Test("Keine Inselzelle liegt unter der Kopfleiste", arguments: missions)
    func nothingUnderTopBar(name: String) throws {
        let map = MissionMap(config: try BalanceConfig.bundledMission(named: name).map)
        for cell in map.buildableCells {
            #expect(!Self.underTopBar(cell), "\(name): \(cell) unter der Kopfleiste")
        }
    }

    @Test("Jede Mission hat Kehre, lange Seite und letzte Linie", arguments: missions)
    func zoneKinds(name: String) throws {
        let kinds = MissionMap(config: try BalanceConfig.bundledMission(named: name).map).zones.map(\.kind)
        #expect(kinds.contains(.turn))
        #expect(kinds.contains(.longSide))
        #expect(kinds.contains(.lastLine), "\(name)")
    }

    /// Jede Insel ist ein eigener Grashügel mit Mauer ringsum. Berühren sich zwei,
    /// stehen zwei Mauern Rücken an Rücken und der Platz liest sich als Raster.
    @Test("Zwei Inseln berühren sich nicht", arguments: missions)
    func zonesApart(name: String) throws {
        let map = MissionMap(config: try BalanceConfig.bundledMission(named: name).map)
        for cell in map.buildableCells {
            for next in [Cell(x: cell.x + 1, y: cell.y), Cell(x: cell.x, y: cell.y + 1)] {
                guard let other = map.zone(of: next) else { continue }
                #expect(other == map.zone(of: cell), "\(name): \(cell) und \(next)")
            }
        }
    }
}
