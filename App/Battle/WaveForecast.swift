import OddlingsCore

/// Was die nächste Welle bringt (A-2, R2): je Gegnerart die Anzahl, in der
/// Reihenfolge ihres ersten Auftretens. Wer Flitzer oder Panzerbestien erst
/// sieht, wenn sie laufen, kann nicht planen (Säule 3).
///
/// Mit mehreren Wegen (A-9, D-243) steht je Art und Eingang ein Eintrag mit dem
/// Eingang daneben: Wer vor dem Rufen nicht weiß, woher die Welle kommt, teilt
/// seine Verteidigung nach Glück statt nach Plan.
///
/// Reine Rechnung aus der Missionsdatei; sie liest keinen Zustand und ändert
/// nichts, damit Knopf und Tests dieselbe Vorschau sehen.
struct WaveForecast: Equatable {
    struct Entry: Equatable {
        let kind: EnemyKind
        let count: Int
        /// Kam in keiner früheren Welle vor: Der Zettel markiert sie. In der
        /// ersten Welle ist nichts neu, sonst stünde dort an jedem Bild ein Zeichen.
        let isNew: Bool
        /// Weg der Gruppe (D-244), 0 ohne Angabe.
        var route: Int = 0
        /// Eingang, nur wenn die Mission mehr als einen Weg hat; sonst steht am
        /// Zettel nichts Neues.
        var entrance: Entrance?
        /// Turm, gegen den diese Art stark ist (T-3, D-451); nil ohne Faktor über 1.
        var counter: TowerKind?
    }

    /// Mehr Einträge passen nicht auf den Zettel; in Region 1 hat keine Welle
    /// mehr Gruppen (M6a: zwei Arten an jedem Eingang).
    static let maxEntries = 4
    /// Bei einem Weg bleibt es bei drei Arten wie bis 0.59: Der breitere Zettel
    /// drängte die Turmtafel in M6b auf die Festung (HudLayoutTests).
    static let maxSingleEntries = 3

    /// Welle, ab 0 gezählt, wie `GameState.waveIndex`.
    let wave: Int
    let entries: [Entry]
    /// Rolle im Bogen (D-233); der Zettel hebt Spitze und Finale hervor (D-236).
    let role: WaveRole?
    /// Wege, auf denen die Welle kommt, in fester Reihenfolge; dort leuchtet der
    /// Pfeil am Eingang, solange sie wartet (D-243). Leer bei nur einem Weg.
    let routes: [Int]
    /// In dieser Welle geht die Lawine ab (R2-D, D-414): Der Zettel warnt, damit man
    /// für den Umweg bauen kann, bevor er gilt.
    let avalanche: Bool

    /// nil, wenn es die Welle nicht gibt oder sie leer ist. Ohne `map` oder mit
    /// nur einem Weg wie bis 0.59: je Art ein Eintrag, kein Eingang.
    init?(waves: [WaveConfig], index: Int, map: MapConfig? = nil, enemies: [EnemyKind: EnemyConfig]? = nil) {
        guard waves.indices.contains(index) else { return nil }
        var seen: [EnemyKind] = []
        for wave in waves[..<index] {
            for group in wave.groups where !seen.contains(group.enemy) { seen.append(group.enemy) }
        }
        let paths = map?.allPaths ?? []
        let several = paths.count > 1
        var keys: [(kind: EnemyKind, route: Int)] = []
        var counts: [Int] = []
        for group in waves[index].groups where group.count > 0 {
            let route = several ? (group.path ?? 0) : 0
            if let at = keys.firstIndex(where: { $0.kind == group.enemy && $0.route == route }) {
                counts[at] += group.count
            } else {
                keys.append((group.enemy, route))
                counts.append(group.count)
            }
        }
        guard !keys.isEmpty else { return nil }
        wave = index
        role = waves[index].role
        entries = zip(keys, counts).prefix(several ? Self.maxEntries : Self.maxSingleEntries).map { key, count in
            let entrance = several && paths.indices.contains(key.route)
                ? Entrance(path: paths[key.route], width: map?.width ?? 0, height: map?.height ?? 0) : nil
            return Entry(kind: key.kind, count: count, isNew: index > 0 && !seen.contains(key.kind),
                         route: key.route, entrance: entrance,
                         counter: enemies?[key.kind]?.strongestCounter())
        }
        var used: [Int] = []
        if several {
            for key in keys where !used.contains(key.route) { used.append(key.route) }
            used.sort()
        }
        routes = used
        avalanche = map?.avalanche.map { $0.wave - 1 == index } ?? false
    }

    var hasNew: Bool { entries.contains(where: \.isNew) }

    /// Spitze oder Finale: Darauf soll man sich einstellen (Säule 3).
    var isClimax: Bool { role == .peak || role == .finale }
}

/// Rand der Karte, an dem ein Weg beginnt (A-9). Koordinaten wie die Karte:
/// y wächst nach unten, also kommt ein Weg mit großem y von Süden.
enum Entrance: Equatable, CaseIterable {
    case west, east, north, south

    /// Der Rand, dem der erste Punkt des Wegs am nächsten liegt; bei Gleichstand
    /// gewinnt die Laufrichtung des ersten Stücks, damit eine Ecke eindeutig ist.
    init(path: [Point], width: Int, height: Int) {
        guard let start = path.first else { self = .west; return }
        let distances: [(Entrance, Double)] = [
            (.west, start.x), (.east, Double(width) - start.x),
            (.north, start.y), (.south, Double(height) - start.y),
        ]
        let nearest = distances.map(\.1).min() ?? 0
        let candidates = distances.filter { $0.1 <= nearest + 1e-9 }.map(\.0)
        if candidates.count > 1, path.count > 1 {
            let dx = path[1].x - start.x, dy = path[1].y - start.y
            let moving: Entrance = abs(dx) >= abs(dy) ? (dx >= 0 ? .west : .east) : (dy >= 0 ? .north : .south)
            if candidates.contains(moving) { self = moving; return }
        }
        self = candidates[0]
    }

    /// Richtung, in die die Gegner hereinlaufen, als Winkel im Bild (0 = nach
    /// rechts, gegen den Uhrzeigersinn, y der Szene nach oben).
    var inwardAngle: Double {
        switch self {
        case .west: 0
        case .south: .pi / 2
        case .east: .pi
        case .north: -.pi / 2
        }
    }

    /// SF-Symbol für das Zeichen am Zettel: der Pfeil zeigt, wohin sie laufen.
    var symbol: String {
        switch self {
        case .west: "arrow.right"
        case .east: "arrow.left"
        case .north: "arrow.down"
        case .south: "arrow.up"
        }
    }
}
