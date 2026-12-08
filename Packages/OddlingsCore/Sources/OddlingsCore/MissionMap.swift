import Foundation

/// Eine Rasterzelle. (0, 0) ist links oben, wie in der Konfiguration.
public struct Cell: Codable, Hashable, Sendable {
    public var x: Int
    public var y: Int

    public init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }

    public var center: Point { Point(x: Double(x) + 0.5, y: Double(y) + 0.5) }
}

/// Was an einer Zelle möglich ist. `occupied` kennt nur, wer die Türme kennt;
/// die Karte selbst unterscheidet die übrigen Fälle.
public enum Placement: Equatable, Sendable {
    case free
    case occupied
    case tooCloseToPath
    /// Landschaft zwischen den Bauinseln (D-141): Wald, Wasser, Fels.
    case outsideZone
    case outsideMap
}

/// Geometrie einer Mission: Weg und Bauzonen. Bauplatz ist jede Zelle, deren
/// Mitte mindestens `minDistanceFromPath` vom Weg entfernt liegt (D-005) und,
/// wenn die Mission Bauinseln hat (D-141), in einer Insel liegt. Der Abstand
/// gilt auch innerhalb der Inseln: Ändert sich der Weg, kann eine Insel nie
/// unbemerkt auf ihm liegen.
public struct MissionMap: Equatable, Sendable {
    public let width: Int
    public let height: Int
    /// Weg 0. Bei Missionen mit einem Weg der einzige (A-9).
    public let path: PathGeometry
    /// Alle Wege, Weg 0 zuerst (A-9), danach die Fluglinien (D-360). Alle enden an
    /// derselben Festung.
    public let routes: [PathGeometry]
    /// So viele der `routes` sind Bodenwege; dahinter folgen die Fluglinien.
    public let groundRouteCount: Int
    /// Anteil der Gegner je Weg in der Mission, Summe 1; gewichtet die Abdeckung
    /// beim Wählen einer Bauzelle. Bei einem Weg genau [1].
    public let routeWeights: [Double]
    /// Zeilenweise sortiert (y, dann x), damit jede Iteration dieselbe Reihenfolge hat.
    public let buildableCells: [Cell]
    /// Bauinseln in der Reihenfolge der Datei; leer bei Missionen ohne Inseln.
    public let zones: [BuildZone]
    private let buildable: [Bool]
    private let distanceOK: [Bool]
    /// Index in `zones` je Zelle, -1 außerhalb; ein Feld statt einer Tabelle,
    /// weil die Simulation nie über Tabellen läuft.
    private let zoneIndex: [Int]
    /// Furten (D-232) wie in der Datei; leer ohne Furt.
    public let fords: [CellRect]
    /// Schneewehen (D-383), wie in der Karte.
    public let snowdrifts: [CellRect]
    /// Lawine (D-410) wie in der Karte; nil ohne.
    public let avalanche: AvalancheConfig?
    /// Strecke, bis zu der gesperrter Weg und Umweg gleich laufen (D-412); 0 ohne Lawine.
    public let avalancheFork: Double
    /// Stollen (D-420) wie in der Karte; leer ohne.
    public let tunnels: [TunnelConfig]
    /// Sichtbare Stücke je Weg (D-423); ohne Stollen genau der Weg selbst, damit die
    /// Abdeckung bitgleich bleibt.
    private let visibleRoutes: [[PathGeometry]]

    /// `routeWeights` je Weg; fehlt es oder passt die Länge nicht, zählt jeder Weg gleich.
    public init(config: MapConfig, routeWeights: [Double]? = nil) {
        width = config.width
        height = config.height
        let routes = config.allPaths.map { PathGeometry(points: $0) }
        self.routes = routes
        groundRouteCount = config.groundPaths.count
        path = routes[0]
        let total = routeWeights?.reduce(0, +) ?? 0
        if let routeWeights, routeWeights.count == routes.count, total > 0 {
            self.routeWeights = routeWeights.map { $0 / total }
        } else {
            let share = 1 / Double(routes.count)
            self.routeWeights = routes.map { _ in share }
        }
        zones = config.zones ?? []
        fords = config.fords ?? []
        snowdrifts = config.snowdrifts ?? []
        avalanche = config.avalanche
        if let avalanche = config.avalanche, config.allPaths.indices.contains(avalanche.path),
           config.allPaths.indices.contains(avalanche.detour) {
            avalancheFork = Self.sharedStart(config.allPaths[avalanche.path], config.allPaths[avalanche.detour]) ?? 0
        } else {
            avalancheFork = 0
        }
        let tunnels = config.tunnels ?? []
        self.tunnels = tunnels
        visibleRoutes = routes.enumerated().map { index, route in
            let inside = tunnels.filter { $0.path == index }.sorted { $0.from < $1.from }
            guard !inside.isEmpty else { return [route] }
            var pieces: [PathGeometry] = []
            var start = 0.0
            for tunnel in inside {
                if let piece = route.slice(from: start, to: tunnel.from) { pieces.append(piece) }
                start = max(start, tunnel.to)
            }
            if let piece = route.slice(from: start, to: route.length) { pieces.append(piece) }
            return pieces
        }
        var index = [Int](repeating: -1, count: max(0, config.width * config.height))
        for (i, zone) in zones.enumerated() {
            for cell in zone.cells where cell.x >= 0 && cell.y >= 0 && cell.x < config.width && cell.y < config.height
                && index[cell.y * config.width + cell.x] < 0 {
                // Erste Insel gewinnt; Überschneidungen weist die Prüfung beim Laden ab.
                index[cell.y * config.width + cell.x] = i
            }
        }
        var flags: [Bool] = [], distance: [Bool] = []
        var cells: [Cell] = []
        for y in 0..<config.height {
            for x in 0..<config.width {
                let cell = Cell(x: x, y: y)
                // Nur Bodenwege sperren (D-360): unter der Fluglinie zu bauen ist die Antwort.
                let far = routes[..<groundRouteCount].allSatisfy { $0.distance(from: cell.center) >= config.minDistanceFromPath }
                let ok = far && (config.zones == nil || index[y * config.width + x] >= 0)
                distance.append(far)
                flags.append(ok)
                if ok { cells.append(cell) }
            }
        }
        zoneIndex = index
        distanceOK = distance
        buildable = flags
        buildableCells = cells
    }

    /// Bauinsel, in der die Zelle liegt; nil außerhalb und bei Missionen ohne Inseln.
    public func zone(of cell: Cell) -> BuildZone? {
        guard contains(cell) else { return nil }
        let i = zoneIndex[cell.y * width + cell.x]
        return i >= 0 ? zones[i] : nil
    }

    /// Liegt die Zelle auf einer Anhöhe (D-231)? Nur Inseln der Art `height`.
    public func isHeight(_ cell: Cell) -> Bool { zone(of: cell)?.kind == .height }

    /// Liegt die Zelle auf einer Klippe (D-384)? Nur Inseln der Art `cliff`.
    public func isCliff(_ cell: Cell) -> Bool { zone(of: cell)?.kind == .cliff }

    /// Liegt ein Punkt in einer Schneewehe (D-383)? Kanten zählen dazu wie bei der Furt.
    public func isSnowdrift(_ point: Point) -> Bool { Self.inside(point, snowdrifts) }

    /// Strecke, auf der zwei Wege Punkt für Punkt gleich sind (Gabel, D-412); nil, wenn
    /// schon der Anfang verschieden ist.
    static func sharedStart(_ a: [Point], _ b: [Point]) -> Double? {
        guard let first = a.first, first == b.first else { return nil }
        var shared = 0.0
        var index = 1
        while index < a.count && index < b.count && a[index] == b[index] {
            shared += a[index - 1].distance(to: a[index])
            index += 1
        }
        return shared
    }

    /// Ist ein Gegner auf diesem Weg an dieser Strecke im Berg (D-421)?
    public func isHidden(route: Int?, distance: Double) -> Bool {
        guard !tunnels.isEmpty else { return false }
        let path = route ?? 0
        return tunnels.contains { $0.path == path && $0.from <= distance && distance < $0.to }
    }

    /// Wie sichtbar ein Gegner ist (D-424): 0 im Berg, 1 draußen, am Mundloch über `fade`
    /// Felder linear. Nur für das Bild; die Regel kennt nur `isHidden`.
    public func visibility(route: Int?, distance: Double, fade: Double) -> Double {
        let path = route ?? 0
        var result = 1.0
        for tunnel in tunnels where tunnel.path == path {
            if tunnel.from <= distance && distance < tunnel.to { return 0 }
            let gap = distance < tunnel.from ? tunnel.from - distance : distance - tunnel.to
            if fade > 0 { result = min(result, min(1, gap / fade)) }
        }
        return result
    }

    /// Liegt die Lawine auf diesem Stand schon (D-416)? Folgt allein aus der Welle.
    public func avalancheHasFallen(waveIndex: Int) -> Bool {
        guard let avalanche else { return false }
        return waveIndex >= avalanche.wave - 1
    }

    static func inside(_ point: Point, _ rects: [CellRect]) -> Bool {
        for rect in rects where point.x >= Double(rect.x) && point.x <= Double(rect.x + rect.width)
            && point.y >= Double(rect.y) && point.y <= Double(rect.y + rect.height) {
            return true
        }
        return false
    }

    /// Ist ein Punkt nass (D-232)? Ein Punkt auf der Kante zählt zur Furt, damit
    /// eine Furt über zwei Rechtecke keine trockene Naht hat.
    public func isFord(_ point: Point) -> Bool {
        guard !fords.isEmpty else { return false }
        for rect in fords where point.x >= Double(rect.x) && point.x <= Double(rect.x + rect.width)
            && point.y >= Double(rect.y) && point.y <= Double(rect.y + rect.height) {
            return true
        }
        return false
    }

    public func contains(_ cell: Cell) -> Bool {
        cell.x >= 0 && cell.y >= 0 && cell.x < width && cell.y < height
    }

    public func isBuildable(_ cell: Cell) -> Bool {
        contains(cell) && buildable[cell.y * width + cell.x]
    }

    /// `occupied` ist die Liste der belegten Zellen (aus den Türmen des Zustands);
    /// eine Liste statt einer Menge, weil die Simulation nie über Mengen läuft.
    public func placement(of cell: Cell, occupied: [Cell]) -> Placement {
        guard contains(cell) else { return .outsideMap }
        guard distanceOK[cell.y * width + cell.x] else { return .tooCloseToPath }
        guard isBuildable(cell) else { return .outsideZone }
        return occupied.contains(cell) ? .occupied : .free
    }

    /// Freie Bauzelle, von der ein Kreis mit `radius` am meisten Weg abdeckt;
    /// `least` sucht die mit dem wenigsten. Strikt besser ersetzt, also gewinnt
    /// bei Gleichstand die erste Zelle in Kartenreihenfolge. Eine Stelle für
    /// den Mitspieler und die Hand des Einstiegs (P2-8), damit beide dieselbe
    /// Zelle meinen.
    /// `hitsAir`: zählt die Fluglinien mit (D-365); ein Turm, der Flieger nicht
    /// trifft, deckt sie nicht ab.
    public func bestCell(radius: Double, excluding occupied: [Cell], least: Bool = false,
                         hitsAir: Bool = true) -> Cell? {
        var best: Cell?, bestValue = -Double.infinity
        for cell in buildableCells where !occupied.contains(cell) {
            let cover = coverage(around: cell.center, radius: radius, includesAir: hitsAir)
            let value = least ? -cover : cover
            if value > bestValue {
                best = cell
                bestValue = value
            }
        }
        return best
    }

    /// Weg eines Gegners; nil heißt Weg 0. Die Wegnummer prüft das Laden.
    public func route(_ index: Int?) -> PathGeometry { routes[index ?? 0] }

    /// Ist der Weg eine Fluglinie (D-360)?
    public func isAirRoute(_ index: Int?) -> Bool { (index ?? 0) >= groundRouteCount }

    /// Ort eines Gegners auf seinem Weg.
    public func position(of enemy: Enemy) -> Point { route(enemy.route).position(at: enemy.distance) }

    /// Abgedeckte Weglänge, über alle Wege nach dem Anteil ihrer Gegner gewichtet.
    /// Bei einem Weg ist das Gewicht genau 1 und das Ergebnis bitgleich zu vorher.
    /// Ohne Fluglinien ist das Ergebnis bitgleich zu vorher (D-365).
    public func coverage(around center: Point, radius: Double, includesAir: Bool = true) -> Double {
        var total = 0.0
        for index in routes.indices where includesAir || index < groundRouteCount {
            // Im Berg trifft niemand (D-423): nur sichtbare Stücke zählen.
            var covered = 0.0
            for piece in visibleRoutes[index] { covered += piece.coverage(around: center, radius: radius) }
            total += routeWeights[index] * covered
        }
        return total
    }

    /// Kürzester Abstand eines Punkts zu irgendeinem Bodenweg.
    public func distanceToPaths(from point: Point) -> Double {
        routes[..<groundRouteCount].map { $0.distance(from: point) }.min() ?? .infinity
    }

    /// Nächster Wegpunkt auf irgendeinem Bodenweg (D-246); bei gleichem Abstand gewinnt
    /// der Weg mit der kleineren Nummer. Fluglinien nicht: Die Fähigkeit schlägt am Boden ein (D-363).
    public func nearestOnPaths(to point: Point) -> (point: Point, route: Int, distance: Double) {
        var best = routes[0].nearest(to: point), bestRoute = 0
        for index in 1..<groundRouteCount {
            let candidate = routes[index].nearest(to: point)
            if candidate.point.distance(to: point) < best.point.distance(to: point) {
                best = candidate
                bestRoute = index
            }
        }
        return (best.point, bestRoute, best.distance)
    }
}
