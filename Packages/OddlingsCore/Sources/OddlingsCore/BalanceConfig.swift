import Foundation

/// Alle Werte einer Mission. Unveränderlich, kommt ausschließlich aus JSON
/// (Architekturregel 7): Wer eine Zahl ändern will, ändert die Datei.
public struct BalanceConfig: Codable, Equatable, Sendable {
    public var simulation: SimulationConfig
    public var mission: MissionConfig
    public var map: MapConfig
    /// Nur zum Nachschlagen. Die Simulation iteriert nie über diese Tabelle
    /// (Architekturregel 6), sondern über `TowerKind.allCases`.
    public var towers: [TowerKind: TowerConfig]
    public var enemies: [EnemyKind: EnemyConfig]
    public var waves: [WaveConfig]
    /// Bauweisen für Balancetests und Vorführung, keine Spielregel: Die
    /// Simulation liest sie nie. Nach Namen nachschlagen, nie darüber iterieren.
    public var simStrategies: [String: [StrategyStep]]?
    /// Name der Bauweise, mit der der Mitspieler die Mission vorführt.
    public var demoStrategy: String?
    /// Festungsfähigkeit der Mission (D-025). Fehlt sie, gibt es keinen Knopf,
    /// und die Simulation lehnt den Befehl ab.
    public var ability: AbilityConfig?
    /// Zwergenbank (D-026, P2-5). Fehlt sie, bietet die Mission keine Bank an,
    /// und die Simulation lehnt den Bau ab.
    public var bank: BankConfig?
    /// Aufwertung auf Stufe 2 je Kampfturm (D-024, P2-6). Fehlt der Abschnitt,
    /// bietet die Mission keine Aufwertung an, und die Simulation lehnt sie ab.
    /// Nur zum Nachschlagen, nie darüber iterieren (Architekturregel 6).
    public var upgrades: [TowerKind: UpgradeConfig]?
    /// Spezialisierungen auf Stufe 3 (D-024, P3-1). Fehlt der Abschnitt, ist
    /// Stufe 2 die höchste. Nur zum Nachschlagen; gefragt wird über
    /// `specializations(for:)`, das `Specialization.allCases` durchgeht (Regel 6).
    public var specializations: [Specialization: SpecializationConfig]?
    /// Gelände mit Regel (A-6, D-230 bis D-232): Faktoren für Anhöhe und Furt.
    /// Wo sie liegen, steht in `map`. Fehlt der Abschnitt, gibt es kein Gelände,
    /// und alles rechnet wie bis 0.56.0.
    public var terrain: TerrainConfig?
    /// Veteran-Stufe (A-10, D-148, D-260). Fehlt sie, hat die Mission keine;
    /// gespielt wird sie über `veteranStage()`, die Simulation kennt keine Stufe.
    public var veteran: VeteranConfig?

    public init(
        simulation: SimulationConfig, mission: MissionConfig, map: MapConfig,
        towers: [TowerKind: TowerConfig], enemies: [EnemyKind: EnemyConfig], waves: [WaveConfig],
        simStrategies: [String: [StrategyStep]]? = nil, demoStrategy: String? = nil,
        ability: AbilityConfig? = nil, bank: BankConfig? = nil, upgrades: [TowerKind: UpgradeConfig]? = nil,
        specializations: [Specialization: SpecializationConfig]? = nil, terrain: TerrainConfig? = nil,
        veteran: VeteranConfig? = nil
    ) {
        self.simulation = simulation
        self.mission = mission
        self.map = map
        self.towers = towers
        self.enemies = enemies
        self.waves = waves
        self.simStrategies = simStrategies
        self.demoStrategy = demoStrategy
        self.ability = ability
        self.bank = bank
        self.upgrades = upgrades
        self.specializations = specializations
        self.terrain = terrain
        self.veteran = veteran
    }

    /// Was die Mission zu bauen anbietet, in fester Reihenfolge: die
    /// Kampftürme, dazu die Bank, wenn die Mission sie hat. Die Oberfläche
    /// fragt nur hier, nie die Tabellen direkt.
    /// Fehlt ein Kampfturm (nur mit `twoTowers`, D-320), bietet die Mission ihn nicht an.
    public var buildable: [TowerKind] {
        TowerKind.combat.filter { towers[$0] != nil } + (bank == nil ? [] : [.bank])
    }

    /// Baupreis einer Turmart, nil, wenn die Mission sie nicht anbietet.
    /// Wie viel zäher ein Gegner ist als seine Art im Grundwert (0.84.2, D-466):
    /// Lebenspunkte des Gegners durch die seiner Art. Die Darstellung gibt zähen
    /// Gegnern damit mehr Wucht; die Simulation liest den Wert nie.
    public func toughness(of enemy: Enemy) -> Double {
        guard let base = enemies[enemy.kind]?.hp, base > 0 else { return 1 }
        return enemy.maxHP / base
    }

    public func cost(of kind: TowerKind) -> Int? {
        kind == .bank ? bank?.cost : towers[kind]?.cost
    }

    /// Preis der Aufwertung, nil, wenn die Mission diese Turmart nicht aufwertet.
    public func upgradeCost(of kind: TowerKind) -> Int? { upgrades?[kind]?.cost }

    /// Höchste Stufe eines Turms in dieser Mission: 2, wenn es für seine Art
    /// eine Aufwertung gibt, sonst 1.
    public func maxLevel(of kind: TowerKind) -> Int { upgrades?[kind] == nil ? 1 : 2 }

    /// Die Werte, mit denen ein Turm auf seiner Stufe kämpft. Die einzige
    /// Stelle, die Stufe 2 rechnet: Simulation, Bot und App fragen hier.
    /// Stufe 2 multipliziert die Werte der Stufe 1 aus dieser Konfiguration,
    /// damit Boni von Volk und Ausrüstung beim Aufwerten erhalten bleiben.
    public func stats(of kind: TowerKind, level: Int) -> TowerConfig? {
        guard let base = towers[kind] else { return nil }
        guard level >= 2, let upgrade = upgrades?[kind] else { return base }
        return upgrade.apply(to: base)
    }

    /// Werte auf Stufe 3: die Spezialisierung auf den Werten der Stufe 2, wie
    /// Stufe 2 auf denen der Stufe 1 (D-084). Nil, wenn die Mission sie nicht
    /// anbietet oder sie zu einem anderen Turm gehört.
    public func stats(of kind: TowerKind, specialization: Specialization) -> TowerConfig? {
        guard specialization.tower == kind, let special = specializations?[specialization],
              let second = stats(of: kind, level: 2) else { return nil }
        return special.apply(to: second)
    }

    public func stats(of tower: Tower) -> TowerConfig? {
        if let specialization = tower.specialization { return stats(of: tower.kind, specialization: specialization) }
        return stats(of: tower.kind, level: tower.level)
    }

    /// Was ein Turm dieser Art auf Stufe 2 werden kann, in fester Reihenfolge.
    /// Leer ohne Aufwertung: Stufe 3 setzt Stufe 2 voraus.
    public func specializations(for kind: TowerKind) -> [Specialization] {
        guard upgrades?[kind] != nil, let offered = specializations else { return [] }
        return Specialization.allCases.filter { $0.tower == kind && offered[$0] != nil }
    }
}

/// Stufe 3 eines Kampfturms (02, „Spezialisierungen“). Jede gehört zu genau
/// einem Turm; das steht hier und nicht in der Datei, weil eine Salve am
/// Sporenturm keine Wertfrage ist. Sumpfpfad (P3-1) und Ruinen (P3-2) je drei.
public enum Specialization: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    /// Salve: trifft mehrere Ziele je Schuss.
    case volley
    /// Gewitterkrone: weitere Sprünge, kein Abfall auf verlangsamten Zielen.
    case stormCrown
    /// Moorherz: größerer Radius, stärkere Verlangsamung.
    case bogHeart
    /// Falkenhorst: große Reichweite, schwerer Schuss, langsamer.
    case falconHold
    /// Funkensäule: erster Treffer stärker, weniger Sprünge.
    case sparkColumn
    /// Fäulnis: Verlangsamte nehmen von allen Türmen mehr Schaden.
    case rot

    public var tower: TowerKind {
        switch self {
        case .volley, .falconHold: .watch
        case .stormCrown, .sparkColumn: .lightning
        case .bogHeart, .rot: .spore
        }
    }
}

/// Preis und Wirkung einer Spezialisierung, gerechnet auf den Werten der Stufe 2.
public struct SpecializationConfig: Codable, Equatable, Sendable {
    public var cost: Int
    /// Faktoren wie bei der Aufwertung; nur zum Nachschlagen.
    public var scale: [TowerStat: Double]?
    /// Ziele je Schuss (Salve). Ersetzt die eins des Wachturms.
    public var targets: Int?
    /// Sprünge zusätzlich zur Kette der Stufe 2 (Gewitterkrone mehr,
    /// Funkensäule weniger). Die Kette bleibt bei mindestens null.
    public var extraJumps: Int?
    /// Sprünge auf verlangsamte Ziele verlieren keinen Schaden (Gewitterkrone).
    public var keepsDamageOnSlowed: Bool?
    /// Schadensfaktor auf alles, was der Sporenpuls verlangsamt (Fäulnis, P3-2).
    public var vulnerableFactor: Double?
    /// Trifft Flieger oder nicht, abweichend vom Turm (D-442: Gewitterkrone in der Luft).
    public var hitsAir: Bool?
    /// Durchschlägt Rüstung wie der Steinregen (Falkenhorst, D-443).
    public var piercesArmor: Bool?
    public init(cost: Int, scale: [TowerStat: Double]? = nil, targets: Int? = nil, extraJumps: Int? = nil,
                keepsDamageOnSlowed: Bool? = nil, vulnerableFactor: Double? = nil,
                hitsAir: Bool? = nil, piercesArmor: Bool? = nil) {
        self.cost = cost
        self.scale = scale
        self.targets = targets
        self.extraJumps = extraJumps
        self.keepsDamageOnSlowed = keepsDamageOnSlowed
        self.vulnerableFactor = vulnerableFactor
        self.hitsAir = hitsAir
        self.piercesArmor = piercesArmor
    }

    public func apply(to second: TowerConfig) -> TowerConfig {
        var tower = UpgradeConfig(cost: cost, scale: scale ?? [:]).apply(to: second)
        if let targets { tower.targets = targets }
        if let extraJumps { tower.chainJumps = (tower.chainJumps ?? 0) + extraJumps }
        if let keepsDamageOnSlowed { tower.keepsDamageOnSlowed = keepsDamageOnSlowed }
        if let vulnerableFactor { tower.vulnerableFactor = vulnerableFactor }
        if let hitsAir { tower.hitsAir = hitsAir }
        if let piercesArmor { tower.piercesArmor = piercesArmor }
        return tower
    }
}

/// Ein Wert eines Kampfturms, den eine Aufwertung skalieren darf.
public enum TowerStat: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case range, damage, attackInterval, chainRadius, slowFactor, slowDuration
}

/// Aufwertung auf Stufe 2 (02, „Aufwertungen“): Preis und Faktoren auf die
/// Werte der Stufe 1. Faktoren statt fester Werte, weil Volk und Ausrüstung
/// die Stufe 1 schon verändert haben (D-084).
public struct UpgradeConfig: Codable, Equatable, Sendable {
    public var cost: Int
    /// Nur zum Nachschlagen; `apply` geht über `TowerStat.allCases`.
    public var scale: [TowerStat: Double]

    public init(cost: Int, scale: [TowerStat: Double]) {
        self.cost = cost
        self.scale = scale
    }

    public func apply(to base: TowerConfig) -> TowerConfig {
        var tower = base
        for stat in TowerStat.allCases {
            guard let factor = scale[stat] else { continue }
            switch stat {
            case .range: tower.range *= factor
            case .damage: tower.damage *= factor
            case .attackInterval: tower.attackInterval *= factor
            case .chainRadius: tower.chainRadius = tower.chainRadius.map { $0 * factor }
            case .slowFactor: tower.slowFactor = tower.slowFactor.map { $0 * factor }
            case .slowDuration: tower.slowDuration = tower.slowDuration.map { $0 * factor }
            }
        }
        return tower
    }
}

/// Ein Schritt einer Bauweise der Balancetests und des Mitspielers: einen
/// Turm bauen oder den ältesten Turm einer Art auf Stufe 1 aufwerten. In der
/// Datei `"watch"` bzw. `"watch+"`, damit Bauweisen lesbar bleiben und alte
/// Dateien gültig.
public enum StrategyStep: Equatable, Sendable, Codable {
    case build(TowerKind)
    case upgrade(TowerKind)
    /// Spezialisiert den ältesten passenden Turm auf Stufe 2 (P3-1). In der
    /// Datei der Name der Spezialisierung, etwa `"volley"`.
    case specialize(Specialization)

    public var kind: TowerKind {
        switch self {
        case .build(let kind), .upgrade(let kind): kind
        case .specialize(let specialization): specialization.tower
        }
    }

    public init(from decoder: any Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        if let specialization = Specialization(rawValue: text) {
            self = .specialize(specialization)
            return
        }
        let upgrade = text.hasSuffix("+")
        guard let kind = TowerKind(rawValue: upgrade ? String(text.dropLast()) : text) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "Unbekannter Schritt \(text)"))
        }
        self = upgrade ? .upgrade(kind) : .build(kind)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .build(let kind): try container.encode(kind.rawValue)
        case .upgrade(let kind): try container.encode(kind.rawValue + "+")
        case .specialize(let specialization): try container.encode(specialization.rawValue)
        }
    }
}

/// Werte der Zwergenbank (04, „Zwergenbank“). Eigener Typ statt `TowerConfig`:
/// Eine Bank hat keine Reichweite, keinen Schaden und keinen Takt, und ein Typ
/// mit Feldern, die für ihn nichts bedeuten, lädt zu Fehlern ein.
public struct BankConfig: Codable, Equatable, Sendable {
    public var cost: Int
    /// Sekunden ab Bau bis zum Beginn des Ertrags. Die erste Auszahlung kommt
    /// nach `delay + interval`.
    public var delay: Double
    /// Sekunden zwischen zwei Auszahlungen
    public var interval: Double
    /// Gold je Auszahlung
    public var payout: Int
    /// Gold, das eine Bank insgesamt auszahlt
    public var cap: Int
    /// Höchstzahl gleichzeitig stehender Banken je Mission
    public var limit: Int

    public init(cost: Int, delay: Double, interval: Double, payout: Int, cap: Int, limit: Int) {
        self.cost = cost
        self.delay = delay
        self.interval = interval
        self.payout = payout
        self.cap = cap
        self.limit = limit
    }
}

/// Welche Festungsfähigkeit (03, „Eine aktive Festungsfähigkeit"). Das Volk
/// bestimmt sie (R-4), die Simulation fragt nur nach der Art, nie nach dem Volk.
public enum AbilityKind: String, Codable, CaseIterable, Sendable {
    /// Wurf auf eine Stelle am Weg: nach `delay` Schaden und Anhalten im Kreis.
    case stoneRain
    /// Mauer quer zum Weg: Wer sie erreicht, steht, bis sie nach `duration` fällt.
    case bulwark
    /// Mal auf eine Stelle: nach `delay` nehmen Getroffene `duration` lang
    /// jeden Treffer mal `damageFactor`.
    case moonMark
}

/// Werte einer Festungsfähigkeit. Ein Typ für alle Arten, die Felder einer Art
/// sind optional; `issues()` verlangt genau die, die die Art braucht. Ein
/// eigener Typ je Art wäre bei drei Arten mehr Code als Nutzen (wie `TowerConfig`).
public struct AbilityConfig: Codable, Equatable, Sendable {
    public var kind: AbilityKind
    /// Heldenname und Erklärung für die Oberfläche; Missionsdateien lassen beides leer.
    public var displayName: String?
    public var displayDescription: String?
    /// Eigenes Symbol der Heldenfähigkeit; Missionsfähigkeiten nutzen den Typ-Fallback.
    public var displaySymbol: String?
    /// Sekunden ab dem Wurf bis zur nächsten Bereitschaft
    public var cooldown: Double
    /// So viele Felder darf der Wurf neben dem Weg liegen; er wird auf den Weg gezogen.
    public var snapDistance: Double
    /// Felder (Steinregen, Mondmal)
    public var radius: Double?
    /// Steinregen
    public var damage: Double?
    /// Sekunden vom Wurf bis zur Wirkung (Steinregen, Mondmal)
    public var delay: Double?
    /// Sekunden, die Getroffene stehen (Steinregen)
    public var stunDuration: Double?
    /// Sekunden, die Mauer oder Mal halten (Bollwerk, Mondmal)
    public var duration: Double?
    /// Faktor auf jeden Treffer, größer als 1 (Mondmal)
    public var damageFactor: Double?

    public init(kind: AbilityKind, cooldown: Double, snapDistance: Double, radius: Double? = nil,
                damage: Double? = nil, delay: Double? = nil, stunDuration: Double? = nil,
                duration: Double? = nil, damageFactor: Double? = nil,
                displayName: String? = nil, displayDescription: String? = nil,
                displaySymbol: String? = nil) {
        self.kind = kind
        self.displayName = displayName
        self.displayDescription = displayDescription
        self.displaySymbol = displaySymbol
        self.cooldown = cooldown
        self.snapDistance = snapDistance
        self.radius = radius
        self.damage = damage
        self.delay = delay
        self.stunDuration = stunDuration
        self.duration = duration
        self.damageFactor = damageFactor
    }

    /// Steinregen, wie bis 0.8.0 die einzige Fähigkeit.
    public init(radius: Double, damage: Double, delay: Double, stunDuration: Double,
                cooldown: Double, snapDistance: Double) {
        self.init(kind: .stoneRain, cooldown: cooldown, snapDistance: snapDistance, radius: radius,
                  damage: damage, delay: delay, stunDuration: stunDuration)
    }

    private enum CodingKeys: String, CodingKey {
        case kind, displayName, displayDescription, displaySymbol, cooldown, snapDistance, radius, damage, delay, stunDuration, duration, damageFactor
    }

    /// Fehlt `kind`, ist es Steinregen: Missionsdateien von 0.8.0 bleiben gültig.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = try c.decodeIfPresent(AbilityKind.self, forKey: .kind) ?? .stoneRain
        displayName = try c.decodeIfPresent(String.self, forKey: .displayName)
        displayDescription = try c.decodeIfPresent(String.self, forKey: .displayDescription)
        displaySymbol = try c.decodeIfPresent(String.self, forKey: .displaySymbol)
        cooldown = try c.decode(Double.self, forKey: .cooldown)
        snapDistance = try c.decode(Double.self, forKey: .snapDistance)
        radius = try c.decodeIfPresent(Double.self, forKey: .radius)
        damage = try c.decodeIfPresent(Double.self, forKey: .damage)
        delay = try c.decodeIfPresent(Double.self, forKey: .delay)
        stunDuration = try c.decodeIfPresent(Double.self, forKey: .stunDuration)
        duration = try c.decodeIfPresent(Double.self, forKey: .duration)
        damageFactor = try c.decodeIfPresent(Double.self, forKey: .damageFactor)
    }
}

public struct SimulationConfig: Codable, Equatable, Sendable {
    public var ticksPerSecond: Int
    public init(ticksPerSecond: Int) { self.ticksPerSecond = ticksPerSecond }
}

/// Sonderregel einer Nebenmission (P3-5, D-320, D-321). Sie ist keine eigene
/// Regel in der Simulation: Was sie verlangt, steht in den Daten der Mission. Die
/// Kennung erlaubt der Prüfung beim Laden genau diese Abweichung und sagt der
/// Oberfläche, welche Zeile sie zeigt.
public enum SpecialRule: String, Codable, Equatable, Sendable {
    /// Nur zwei Kampftürme; der dritte fehlt in `towers`.
    case twoTowers
    /// Gegner bringen kein Gold; Gold gibt es nur am Start und aus der Bank.
    case emptyPurse
}

public struct MissionConfig: Codable, Equatable, Sendable {
    public var id: String
    public var fortressLives: Int
    public var startGold: Int
    /// Sekunden
    public var firstWaveDelay: Double
    /// Sekunden
    public var timeBetweenWaves: Double
    public var sellRefundRate: Double
    /// Fehlt sie, gibt jeder Sieg einen Stern. Optional, damit Regeltests
    /// ohne Kampagne auskommen.
    public var stars: StarThresholds?
    /// Gold je eingesparter Sekunde, wenn die nächste Welle früher gerufen
    /// wird (D-009, E8). Fehlt er, gibt es keinen Bonus.
    public var earlyCallBonus: Double?
    /// Nur in Nebenmissionen (P3-5).
    public var specialRule: SpecialRule?

    public init(
        id: String, fortressLives: Int, startGold: Int,
        firstWaveDelay: Double, timeBetweenWaves: Double, sellRefundRate: Double,
        stars: StarThresholds? = nil, earlyCallBonus: Double? = nil, specialRule: SpecialRule? = nil
    ) {
        self.id = id
        self.fortressLives = fortressLives
        self.startGold = startGold
        self.firstWaveDelay = firstWaveDelay
        self.timeBetweenWaves = timeBetweenWaves
        self.sellRefundRate = sellRefundRate
        self.stars = stars
        self.earlyCallBonus = earlyCallBonus
        self.specialRule = specialRule
    }
}

/// Wie viele Leben nach dem Sieg für zwei und drei Sterne übrig sein müssen (05).
public struct StarThresholds: Codable, Equatable, Sendable {
    public var two: Int
    public var three: Int

    public init(two: Int, three: Int) {
        self.two = two
        self.three = three
    }
}

public struct MapConfig: Codable, Equatable, Sendable {
    public var width: Int
    public var height: Int
    /// Mindestabstand einer Zellmitte zum Weg, damit dort gebaut werden darf.
    public var minDistanceFromPath: Double
    public var path: [Point]
    /// Bauinseln (D-141, A-4). Fehlt das Feld, ist jede Zelle mit Abstand zum Weg
    /// Bauplatz wie bis 0.29; so bleiben die Missionen, die noch keine Inseln
    /// haben, und ihre Prüfsummen unverändert.
    public var zones: [BuildZone]?
    /// Furten (A-6, D-232): Rechtecke, in denen ein Gegner nass ist. Die Wirkung
    /// steht in `BalanceConfig.terrain.ford`.
    public var fords: [CellRect]?
    /// Schneewehen (R2-B Teil 3, D-383): Rechtecke auf dem Weg, in denen Bodengegner
    /// langsamer laufen. Die Wirkung steht in `BalanceConfig.terrain.snowdrift`.
    public var snowdrifts: [CellRect]?
    /// Weitere Wege (A-9, D-244): `path` ist Weg 0, dies sind Weg 1, 2 …; alle enden in
    /// derselben Festung. Fehlt das Feld, gibt es nur einen Weg wie bis 0.59 und die
    /// Prüfsummen bleiben unverändert.
    public var paths: [[Point]]?
    /// Fluglinien (R2-A, D-360): zählen hinter den Bodenwegen weiter. Sie enden an der
    /// Festung, sperren aber keinen Bauplatz. Fehlt das Feld, gibt es keine.
    public var airPaths: [[Point]]?
    /// Gestalt der Torburg (R2-B, D-372), etwa `snow` für die verschneite. Nur Darstellung:
    /// Die App wählt damit das Bild `fortress_<gestalt>`; die Simulation liest es nie.
    public var fortressSkin: String?
    /// Lawine (R2-D, D-410): sperrt ab einer Welle einen Bodenweg. Fehlt das Feld, gibt
    /// es keine, und Stände wie Prüfsummen bleiben unverändert.
    public var avalanche: AvalancheConfig?
    /// Stollen (R2-D Teil 2, D-420): Strecken eines Bodenwegs im Berg. Fehlt das Feld,
    /// gibt es keine, und Stände wie Prüfsummen bleiben unverändert.
    public var tunnels: [TunnelConfig]?

    public init(width: Int, height: Int, minDistanceFromPath: Double, path: [Point], zones: [BuildZone]? = nil,
                fords: [CellRect]? = nil, paths: [[Point]]? = nil, airPaths: [[Point]]? = nil,
                fortressSkin: String? = nil, snowdrifts: [CellRect]? = nil, avalanche: AvalancheConfig? = nil,
                tunnels: [TunnelConfig]? = nil) {
        self.width = width
        self.height = height
        self.minDistanceFromPath = minDistanceFromPath
        self.path = path
        self.zones = zones
        self.fords = fords
        self.paths = paths
        self.airPaths = airPaths
        self.fortressSkin = fortressSkin
        self.snowdrifts = snowdrifts
        self.avalanche = avalanche
        self.tunnels = tunnels
    }

    /// Bodenwege in fester Reihenfolge, Weg 0 zuerst.
    public var groundPaths: [[Point]] { [path] + (paths ?? []) }

    /// Alle Wege: erst die Bodenwege, dann die Fluglinien (D-360).
    public var allPaths: [[Point]] { groundPaths + (airPaths ?? []) }
}

/// Lawine (R2-D, D-410 bis D-413): Zu Beginn der Welle `wave` (ab 1) verschüttet ein
/// Schneebrett `rect` den Bodenweg `path` gleich hinter seiner Gabel mit `detour`.
/// Welche Gruppe welchen Weg nimmt, sagen weiter die Wellen selbst (D-413).
public struct AvalancheConfig: Codable, Equatable, Sendable {
    public var path: Int
    public var detour: Int
    public var wave: Int
    public var rect: CellRect

    public init(path: Int, detour: Int, wave: Int, rect: CellRect) {
        self.path = path
        self.detour = detour
        self.wave = wave
        self.rect = rect
    }
}

/// Stollen (R2-D Teil 2, D-420, D-421): Auf dem Bodenweg `path` ist ein Gegner mit
/// `from ≤ distance < to` im Berg und kein Ziel. Strecke in Feldern, wie `Enemy.distance`.
public struct TunnelConfig: Codable, Equatable, Sendable {
    public var path: Int
    public var from: Double
    public var to: Double

    public init(path: Int, from: Double, to: Double) {
        self.path = path
        self.from = from
        self.to = to
    }
}

/// Wirkung des Geländes (A-6). Nur Faktoren; wo das Gelände liegt, sagt die Karte.
public struct TerrainConfig: Codable, Equatable, Sendable {
    public var height: HeightConfig?
    public var ford: FordConfig?
    /// Schneewehe (R2-B Teil 3, D-383).
    public var snowdrift: SnowdriftConfig?
    /// Klippe (R2-B Teil 3, D-384).
    public var cliff: CliffConfig?
    /// Lawine (R2-D, D-412).
    public var avalanche: AvalancheRule?
    /// Stollen (R2-D Teil 2, D-422).
    public var tunnel: TunnelRule?

    public init(height: HeightConfig? = nil, ford: FordConfig? = nil, snowdrift: SnowdriftConfig? = nil,
                cliff: CliffConfig? = nil, avalanche: AvalancheRule? = nil, tunnel: TunnelRule? = nil) {
        self.height = height
        self.ford = ford
        self.snowdrift = snowdrift
        self.cliff = cliff
        self.avalanche = avalanche
        self.tunnel = tunnel
    }

    /// Stollen (D-422), alles in Feldern: Mindestlänge im Berg, Raum vom Wegbeginn bis zum
    /// Mundloch (niemand erscheint im Berg) und hinter dem Ausgang bis zum Tor.
    public struct TunnelRule: Codable, Equatable, Sendable {
        public var minLength: Double
        public var entrySpace: Double
        public var exitSpace: Double

        public init(minLength: Double, entrySpace: Double, exitSpace: Double) {
            self.minLength = minLength
            self.entrySpace = entrySpace
            self.exitSpace = exitSpace
        }
    }

    /// Lawine (D-412): Wie weit hinter der Gabel das Schneebrett höchstens liegen darf,
    /// in Feldern. Weiter hinten liefe, wer schon abgebogen ist, durch den Schnee.
    public struct AvalancheRule: Codable, Equatable, Sendable {
        public var forkSlack: Double

        public init(forkSlack: Double) { self.forkSlack = forkSlack }
    }

    /// Schneewehe (D-383): Bodengegner darin laufen langsamer, Flieger nie.
    public struct SnowdriftConfig: Codable, Equatable, Sendable {
        /// Tempo eines Bodengegners in der Wehe mal diesen Faktor, in (0, 1].
        public var speedFactor: Double

        public init(speedFactor: Double) { self.speedFactor = speedFactor }
    }

    /// Klippe (D-384): wie die Anhöhe, dazu trifft ein Turm darauf Flieger weiter.
    public struct CliffConfig: Codable, Equatable, Sendable {
        /// Reichweite am Boden mal diesen Faktor, mindestens 1 (wie `HeightConfig`).
        public var rangeFactor: Double
        /// Reichweite gegen Flieger: Grundreichweite mal diesen Faktor, mindestens `rangeFactor`.
        public var airRangeFactor: Double
        /// So viele Felder hat eine Klippe höchstens.
        public var maxCells: Int

        public init(rangeFactor: Double, airRangeFactor: Double, maxCells: Int) {
            self.rangeFactor = rangeFactor
            self.airRangeFactor = airRangeFactor
            self.maxCells = maxCells
        }
    }

    /// Anhöhe (D-231): eine kleine Insel, von der ein Turm weiter sieht.
    public struct HeightConfig: Codable, Equatable, Sendable {
        /// Reichweite eines Turms auf der Anhöhe mal diesen Faktor, mindestens 1.
        public var rangeFactor: Double
        /// So viele Felder hat eine Anhöhe höchstens; sonst wäre sie eine lange Seite mit Bonus.
        public var maxCells: Int

        public init(rangeFactor: Double, maxCells: Int) {
            self.rangeFactor = rangeFactor
            self.maxCells = maxCells
        }
    }

    /// Furt (D-232): Gegner im Wasser sind langsamer und leiten den Blitz weiter.
    public struct FordConfig: Codable, Equatable, Sendable {
        /// Tempo eines nassen Gegners mal diesen Faktor, in (0, 1].
        public var speedFactor: Double
        /// Sprungradius des Blitzes von einem nassen Gegner aus mal diesen Faktor, mindestens 1.
        public var chainRadiusFactor: Double

        public init(speedFactor: Double, chainRadiusFactor: Double) {
            self.speedFactor = speedFactor
            self.chainRadiusFactor = chainRadiusFactor
        }
    }
}

/// Eine Bauinsel: ein gestalteter Ort, an dem gebaut werden darf, aus einem oder
/// mehreren Rechtecken (eine Insel darf ein L sein). Die Art beschreibt nur die
/// Absicht des Leveldesigns ([aaa-leveldesign](docs/konzepte/aaa-leveldesign.md))
/// und wirkt nicht als Regel; das Labor zählt Siege je Insel über `id`.
public struct BuildZone: Codable, Equatable, Sendable {
    public var id: String
    public var kind: Kind
    public var rects: [CellRect]

    public enum Kind: String, Codable, Sendable, CaseIterable {
        /// Innen an einer Kehre, sieht mehrere Wegstücke: der starke, enge Ort.
        case turn
        /// An einer langen Geraden: viel Platz, wenig Weg je Turm.
        case longSide
        /// Nahe am Eingang: früh treffen, wenig Zeit im Bereich.
        case outpost
        /// Vor der Festung: Sicherheit, wenn vorn etwas durchbricht.
        case lastLine
        /// Anhöhe (D-231): klein und erhöht, ein Turm darauf sieht weiter. Die
        /// Art mit Regel; der Faktor steht in `terrain.height`.
        case height
        /// Klippe (R2-B Teil 3, D-384): wie die Anhöhe, dazu trifft ein Turm darauf
        /// Flieger weiter. Die Faktoren stehen in `terrain.cliff`.
        case cliff
    }

    public init(id: String, kind: Kind, rects: [CellRect]) {
        self.id = id
        self.kind = kind
        self.rects = rects
    }

    /// Zellen der Insel, zeilenweise sortiert (y, dann x), ohne Doppelte.
    public var cells: [Cell] {
        var found: [Cell] = []
        for rect in rects {
            for cell in rect.cells where !found.contains(cell) { found.append(cell) }
        }
        return found.sorted { ($0.y, $0.x) < ($1.y, $1.x) }
    }
}

/// Rechteck aus ganzen Zellen. Im JSON als `[x, y, breite, höhe]`, wie Punkte als Liste.
public struct CellRect: Codable, Equatable, Sendable {
    public var x: Int
    public var y: Int
    public var width: Int
    public var height: Int

    public init(x: Int, y: Int, width: Int, height: Int) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public init(from decoder: any Decoder) throws {
        var container = try decoder.unkeyedContainer()
        x = try container.decode(Int.self)
        y = try container.decode(Int.self)
        width = try container.decode(Int.self)
        height = try container.decode(Int.self)
        if !container.isAtEnd {
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "Rechteck braucht genau vier Zahlen: x, y, Breite, Höhe")
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(x)
        try container.encode(y)
        try container.encode(width)
        try container.encode(height)
    }

    /// Zeilenweise; leer bei Breite oder Höhe unter 1.
    public var cells: [Cell] {
        guard width > 0, height > 0 else { return [] }
        return (y..<(y + height)).flatMap { row in (x..<(x + width)).map { Cell(x: $0, y: row) } }
    }
}

/// Punkt in Feldern. Im JSON als `[x, y]`, weil die Wegliste sonst unlesbar lang wird.
public struct Point: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public init(from decoder: any Decoder) throws {
        var container = try decoder.unkeyedContainer()
        x = try container.decode(Double.self)
        y = try container.decode(Double.self)
        if !container.isAtEnd {
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "Ein Punkt hat genau zwei Koordinaten.")
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(x)
        try container.encode(y)
    }
}

public enum TowerKind: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case watch, lightning, spore
    /// Zwergenbank: kein Kampf, Ertrag nach Verzögerung (D-026).
    case bank

    /// Die Türme, die kämpfen und in `towers` stehen. Feuern und Prüfung laufen
    /// nur über sie.
    public static let combat: [TowerKind] = [.watch, .lightning, .spore]
}

public enum EnemyKind: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case raider, runner, brute
    /// Boss von Region 1 (P3-4). Was er kann, steht in `EnemyConfig.boss`.
    case moorKing
    /// Heiler und Teiler (D-143, A-6). Was sie können, steht in `EnemyConfig.heal`
    /// und `.split`; der Name im Code gibt Bild, Ton und Text einen festen Schlüssel.
    case witch, puffball, sporeling
    /// Schattenflieger (R2-A, D-361): zieht auf einer Fluglinie, `EnemyConfig.flying`.
    case shadowFlyer
    /// Schildträger (R2-C, D-390): Treffer von vorn prallen ab, `EnemyConfig.shield`.
    case shieldBearer
}

/// Wen ein Turm mit Einzelziel zuerst nimmt (07, „Zielwahl“). Wählbar ab
/// Stufe 2; bis dahin und ohne Wahl gilt `first`.
public enum TargetMode: String, Codable, CaseIterable, Sendable {
    /// Am weitesten auf dem Weg.
    case first
    /// Am wenigsten weit auf dem Weg.
    case last
    /// Größtes Höchstleben: die zäheste Art, nicht der gerade vollste.
    case strongest

    /// Reihenfolge des Knopfs: Erster → Letzter → Stärkster → Erster.
    public var next: TargetMode {
        switch self {
        case .first: .last
        case .last: .strongest
        case .strongest: .first
        }
    }
}

public enum Targeting: String, Codable, Sendable {
    /// Der Gegner, der am weitesten auf dem Weg ist.
    case first
    /// Alle in Reichweite gleichzeitig.
    case aura
}

/// Ein Typ für alle Türme, die Rollen über optionale Felder. Reicht für drei
/// Türme; umgebaut wird erst, wenn der vierte Rollentyp es verlangt (data-models.md).
public struct TowerConfig: Codable, Equatable, Sendable {
    public var cost: Int
    public var range: Double
    public var damage: Double
    /// Sekunden
    public var attackInterval: Double
    public var targeting: Targeting
    public var chainJumps: Int?
    public var chainRadius: Double?
    public var chainFalloff: Double?
    public var slowFactor: Double?
    /// Sekunden
    public var slowDuration: Double?
    /// Ziele je Schuss eines Einzelziel-Turms; fehlt es, eines (Salve, P3-1).
    public var targets: Int?
    /// Kettensprünge auf verlangsamte Ziele ohne Abfall (Gewitterkrone, P3-1).
    public var keepsDamageOnSlowed: Bool?
    /// Der Puls macht verlangsamte Gegner für die Dauer der Verlangsamung
    /// verwundbar (Fäulnis, P3-2).
    public var vulnerableFactor: Double?
    /// Trifft Flieger (R2-A, D-362). Fehlt es, schießt der Turm an ihnen vorbei;
    /// Aufwertung und Spezialisierung erben es.
    public var hitsAir: Bool?
    /// Durchschlägt Rüstung (D-443). Kommt nur über eine Spezialisierung (Falkenhorst).
    public var piercesArmor: Bool?

    public init(
        cost: Int, range: Double, damage: Double, attackInterval: Double, targeting: Targeting,
        chainJumps: Int? = nil, chainRadius: Double? = nil, chainFalloff: Double? = nil,
        slowFactor: Double? = nil, slowDuration: Double? = nil, targets: Int? = nil,
        keepsDamageOnSlowed: Bool? = nil, vulnerableFactor: Double? = nil, hitsAir: Bool? = nil,
        piercesArmor: Bool? = nil
    ) {
        self.cost = cost
        self.range = range
        self.damage = damage
        self.attackInterval = attackInterval
        self.targeting = targeting
        self.chainJumps = chainJumps
        self.chainRadius = chainRadius
        self.chainFalloff = chainFalloff
        self.slowFactor = slowFactor
        self.slowDuration = slowDuration
        self.targets = targets
        self.keepsDamageOnSlowed = keepsDamageOnSlowed
        self.vulnerableFactor = vulnerableFactor
        self.hitsAir = hitsAir
        self.piercesArmor = piercesArmor
    }
}

extension BalanceConfig {
    /// Ob ein Gegner der Mission Rüstung trägt (P2-10); Bots und Hinweise fragen hier.
    public var hasArmoredEnemies: Bool {
        EnemyKind.allCases.contains { (enemies[$0]?.armor ?? 0) > 0 }
    }
}

public struct EnemyConfig: Codable, Equatable, Sendable {
    public var hp: Double
    /// Felder je Sekunde
    public var speed: Double
    public var reward: Int
    public var leakDamage: Int
    /// Rüstung (K7, P2-10): fester Abzug je Turmtreffer. Fehlt sie, gibt es keine.
    public var armor: Double? = nil
    /// Anteil eines Treffers, den die Rüstung nie schluckt; nur zusammen mit `armor`.
    public var armorMinShare: Double? = nil
    /// Anteil einer Verlangsamung, der wirkt (K7: Bosse halbieren sie). Fehlt er, wirkt sie ganz.
    public var slowScale: Double? = nil
    /// Schild und Ruf eines Bosses (P3-4). Fehlt es, ist der Gegner kein Boss.
    public var boss: BossConfig? = nil
    /// Heilt andere Gegner in der Nähe (Moorhexe, D-175). Fehlt es, heilt er nicht.
    public var heal: HealConfig? = nil
    /// Zerfällt beim Tod in kleinere Gegner (Pilzbalg, D-176).
    public var split: SplitConfig? = nil
    /// Fliegt auf einer Fluglinie (R2-A, D-361): nur Türme mit `hitsAir` treffen ihn,
    /// Sporen, Fähigkeit, Mauer und Furt nicht (D-363). Fehlt es, läuft er am Boden.
    public var flying: Bool? = nil
    /// Schild in Laufrichtung (R2-C, D-391): Treffer von vorn machen weniger Schaden,
    /// und wer dicht dahinter läuft, ist mitgeschützt (D-392). Fehlt es, kein Schild.
    public var shield: ShieldConfig? = nil
    /// Konter (D-441, D-443): Faktor auf den Treffer eines Turms (`watch`, `lightning`,
    /// `spore`) oder einer Spezialisierung (`volley`, …), vor Schild und Rüstung. Die
    /// Spezialisierung schlägt ihren Turm; fehlt beides, gilt 1. Null beim Sporenturm
    /// heißt auch: keine Verlangsamung. Nur Nachschlagen, nie darüber iterieren (Regel 6).
    public var towerFactors: [String: Double]? = nil

    public init(hp: Double, speed: Double, reward: Int, leakDamage: Int,
                armor: Double? = nil, armorMinShare: Double? = nil,
                slowScale: Double? = nil, boss: BossConfig? = nil,
                heal: HealConfig? = nil, split: SplitConfig? = nil, flying: Bool? = nil,
                shield: ShieldConfig? = nil, towerFactors: [String: Double]? = nil) {
        self.hp = hp
        self.speed = speed
        self.reward = reward
        self.leakDamage = leakDamage
        self.armor = armor
        self.armorMinShare = armorMinShare
        self.slowScale = slowScale
        self.boss = boss
        self.heal = heal
        self.split = split
        self.flying = flying
        self.shield = shield
        self.towerFactors = towerFactors
    }

    /// Fliegt der Gegner (D-361)? Eine Stelle für Simulation, Prüfung und Bild.
    public var isFlying: Bool { flying ?? false }

    /// Konterfaktor eines Turms dieser Art und Spezialisierung (D-443).
    public func factor(against kind: TowerKind, specialization: Specialization? = nil) -> Double {
        if let specialization, let value = towerFactors?[specialization.rawValue] { return value }
        return towerFactors?[kind.rawValue] ?? 1
    }

    /// Der Kampfturm, gegen den diese Art am stärksten getroffen wird (Faktor über 1),
    /// für den Wellenzettel (T-3, D-451). Bei Gleichstand gilt die Reihenfolge von
    /// `TowerKind.combat`, damit der Zettel bei jedem Start dasselbe zeigt.
    public func strongestCounter(among kinds: [TowerKind] = TowerKind.combat) -> TowerKind? {
        var best: (kind: TowerKind, factor: Double)?
        for kind in kinds {
            let value = factor(against: kind)
            if value > 1, value > (best?.factor ?? 1) { best = (kind, value) }
        }
        return best?.kind
    }
}

/// Schild eines Gegners (R2-C, D-391, D-392). Gemessen wird der Winkel zwischen
/// Laufrichtung und der Richtung zur Quelle des Treffers.
public struct ShieldConfig: Codable, Equatable, Sendable {
    /// Halber Öffnungswinkel nach vorn in Grad; liegt die Quelle darin, hält der Schild.
    public var frontArc: Double
    /// Anteil des Schadens, der von vorn durchkommt (0 bis 1).
    public var frontScale: Double
    /// So weit (Felder Weg) dahinter ist ein anderer Bodengegner mitgeschützt.
    public var coverRange: Double

    public init(frontArc: Double, frontScale: Double, coverRange: Double) {
        self.frontArc = frontArc
        self.frontScale = frontScale
        self.coverRange = coverRange
    }
}

/// Heiler (D-175): alle `interval` Sekunden bekommt jeder andere lebende
/// Gegner im Umkreis `radius` (Felder) `share` seines Höchstlebens zurück.
public struct HealConfig: Codable, Equatable, Sendable {
    public var radius: Double
    public var interval: Double
    public var share: Double

    public init(radius: Double, interval: Double, share: Double) {
        self.radius = radius
        self.interval = interval
        self.share = share
    }
}

/// Teiler (D-176): stirbt der Gegner durch Schaden, erscheinen `count` der Art
/// `into` an seiner Stelle, je `spread` Felder auseinander.
public struct SplitConfig: Codable, Equatable, Sendable {
    public var into: EnemyKind
    public var count: Int
    public var spread: Double

    public init(into: EnemyKind, count: Int, spread: Double) {
        self.into = into
        self.count = count
        self.spread = spread
    }
}

/// Zweite Phase eines Bosses (P3-4): Fällt sein Leben auf `shieldAt` (Anteil
/// am Höchstleben), bleibt er `shieldDuration` Sekunden stehen, nimmt keinen
/// Schaden und ruft alle `summonEvery` Sekunden `summonCount` Gegner der Art
/// `summon` mit `summonHPScale` ihres Lebens an seiner Stelle.
public struct BossConfig: Codable, Equatable, Sendable {
    public var shieldAt: Double
    public var shieldDuration: Double
    public var summonEvery: Double
    public var summon: EnemyKind
    public var summonCount: Int
    public var summonHPScale: Double

    public init(shieldAt: Double, shieldDuration: Double, summonEvery: Double,
                summon: EnemyKind, summonCount: Int, summonHPScale: Double) {
        self.shieldAt = shieldAt
        self.shieldDuration = shieldDuration
        self.summonEvery = summonEvery
        self.summon = summon
        self.summonCount = summonCount
        self.summonHPScale = summonHPScale
    }
}

public struct WaveConfig: Codable, Equatable, Sendable {
    public var hpScale: Double
    public var groups: [SpawnGroup]
    /// Rolle im Spannungsbogen (A-6, D-233). Nur Beschreibung und Prüfung,
    /// keine Regel: Die Simulation liest sie nie.
    public var role: WaveRole?

    public init(hpScale: Double, groups: [SpawnGroup], role: WaveRole? = nil) {
        self.hpScale = hpScale
        self.groups = groups
        self.role = role
    }
}

/// Rolle einer Welle im Bogen der Mission ([Leveldesign](docs/konzepte/aaa-leveldesign.md#wellendramaturgie)).
public enum WaveRole: String, Codable, CaseIterable, Sendable {
    /// Eine Art, wenige, langsam: die erste Welle.
    case intro
    /// Eine neue Mischung, mittel.
    case probe
    /// Wenig Gegner, Zeit zum Ausbauen.
    case breather
    /// Die Frage der Mission in voller Härte; genau eine je Mission.
    case peak
    /// Alles Gelernte oder der Boss: die letzte Welle.
    case finale
}

public struct SpawnGroup: Codable, Equatable, Sendable {
    public var enemy: EnemyKind
    public var count: Int
    /// Sekunden zwischen zwei Gegnern der Gruppe
    public var interval: Double
    /// Sekunden ab Wellenbeginn
    public var delay: Double?
    /// Weg der Gruppe (A-9, D-244); fehlt es, Weg 0.
    public var path: Int?

    public init(enemy: EnemyKind, count: Int, interval: Double, delay: Double? = nil, path: Int? = nil) {
        self.enemy = enemy
        self.count = count
        self.interval = interval
        self.delay = delay
        self.path = path
    }
}
