import Foundation

// MARK: - Welt aus der Datei

/// Eine Region auf der Weltkarte (W-1, Konzept w-1-weltkarte.md). Lage und
/// Bedingung stehen in `world.json`; was in ihr zu spielen ist, steht in der
/// Regionsdatei, auf die `campaign` zeigt.
public struct WorldRegion: Codable, Equatable, Sendable {
    public var id: String
    /// Kennung der Regionsdatei (`CampaignConfig.id`). Fehlt, solange die Region
    /// nicht gebaut ist: Ihre Wolken reißen dann auf, aber sie zeigt „Bald“.
    public var campaign: String?
    /// Lage im Weltbild als Anteil von Breite und Höhe. Bei einer gebauten
    /// Region ist es genau der Ausschnitt, in dem ihre Regionskarte liegt
    /// (Match-Cut, D-345): gleiches Seitenverhältnis wie die Regionskarte.
    public var rect: WorldRect
    /// Region, deren Boss besiegt sein muss. Fehlt bei der Startregion.
    public var after: String?
    /// Gehört zur Vollversion (D-015). Gilt bis zum Kauf in Phase 5 als erfüllt (D-352).
    public var purchase: Bool?
    /// Erweiterung, die es noch nicht gibt: bleibt immer unter Wolken.
    public var expansion: Bool?

    public init(id: String, campaign: String? = nil, rect: WorldRect, after: String? = nil,
                purchase: Bool? = nil, expansion: Bool? = nil) {
        self.id = id
        self.campaign = campaign
        self.rect = rect
        self.after = after
        self.purchase = purchase
        self.expansion = expansion
    }
}

public struct WorldRect: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var center: Point { Point(x: x + width / 2, y: y + height / 2) }

    func overlaps(_ other: WorldRect) -> Bool {
        x < other.x + other.width && other.x < x + width && y < other.y + other.height && other.y < y + height
    }
}

public struct WorldConfig: Codable, Equatable, Sendable {
    public var id: String
    /// Seitenverhältnis des Weltbilds (Breite durch Höhe).
    public var aspect: Double
    /// Reihenfolge der Datei = Reihenfolge des Spiels und des goldenen Wegs.
    public var regions: [WorldRegion]
    /// Der goldene Weg zwischen den Regionen, als Punkte im Weltbild (Anteile).
    /// Abschnitt `i` führt von Region `i` zu Region `i + 1` (`roadStops`).
    public var road: [Point]
    /// Index in `road`, an dem jede Region liegt, in Reihenfolge der Regionen.
    public var roadStops: [Int]

    public init(id: String, aspect: Double, regions: [WorldRegion], road: [Point] = [], roadStops: [Int] = []) {
        self.id = id
        self.aspect = aspect
        self.regions = regions
        self.road = road
        self.roadStops = roadStops
    }

    public func region(_ id: String) -> WorldRegion? { regions.first { $0.id == id } }

    /// Der Abschnitt des goldenen Wegs, der zu dieser Region führt. Leer für
    /// die erste Region und ohne Weg in der Datei.
    public func road(to regionID: String) -> [Point] {
        guard let index = regions.firstIndex(where: { $0.id == regionID }), index > 0,
              roadStops.count == regions.count else { return [] }
        let from = roadStops[index - 1], to = roadStops[index]
        guard from >= 0, to < road.count, from < to else { return [] }
        return Array(road[from...to])
    }
}

// MARK: - Zustand aus dem Fortschritt

public enum WorldLockReason: Equatable, Sendable {
    /// Der Boss dieser Region ist noch nicht besiegt.
    case after(String)
    /// Erweiterung, die es noch nicht gibt.
    case expansion
}

public enum WorldRegionState: Equatable, Sendable {
    /// Spielbar, Boss noch nicht besiegt.
    case open(stars: Int, maximum: Int)
    /// Boss besiegt; weiter spielbar für Sterne und Veteran.
    case completed(stars: Int, maximum: Int)
    /// Die Wolken sind offen, aber die Region ist noch nicht gebaut.
    case comingSoon
    case locked(WorldLockReason)

    public var isEnterable: Bool {
        switch self {
        case .open, .completed: true
        case .comingSoon, .locked: false
        }
    }

    /// Wolken weg: Die Region ist offen, beendet oder kommt bald.
    public var isRevealed: Bool {
        if case .locked = self { false } else { true }
    }
}

extension WorldConfig {
    /// Ein Fortschritt für alle Regionen: Knotenkennungen sind über die ganze
    /// Welt eindeutig (Prüfung `duplicateNode`), also braucht der Spielstand
    /// keine Aufteilung je Region (D-355).
    public func state(of region: WorldRegion, campaigns: [CampaignConfig], progress: CampaignProgress) -> WorldRegionState {
        if region.expansion == true { return .locked(.expansion) }
        if let previous = region.after, !bossDefeated(previous, campaigns: campaigns, progress: progress) {
            return .locked(.after(previous))
        }
        // `purchase` gilt bis Phase 5 als erfüllt (D-352): kein Kauf, kein Zweig.
        guard let campaign = Self.campaign(of: region, in: campaigns) else { return .comingSoon }
        let stars = campaign.nodes.reduce(0) { $0 + progress.stars(for: $1.id) }
        let maximum = campaign.maximumStars
        return bossDefeated(region.id, campaigns: campaigns, progress: progress)
            ? .completed(stars: stars, maximum: maximum) : .open(stars: stars, maximum: maximum)
    }

    /// Boss besiegt heißt: Der Bossknoten der Region hat Sterne. Eine Region ohne
    /// gebaute Kampagne hat keinen Boss und ist nie beendet.
    public func bossDefeated(_ regionID: String, campaigns: [CampaignConfig], progress: CampaignProgress) -> Bool {
        guard let region = region(regionID), let campaign = Self.campaign(of: region, in: campaigns),
              let boss = campaign.nodes.first(where: { $0.kind == .boss }) else { return false }
        return progress.stars(for: boss.id) > 0
    }

    /// Regionen, deren Wolken offen sind, die der Spieler aber noch nicht hat
    /// aufgehen sehen. Die Startregion braucht keinen Moment (D-351).
    public func pendingReveals(campaigns: [CampaignConfig], progress: CampaignProgress, seen: [String]) -> [String] {
        regions.dropFirst().compactMap { region in
            guard !seen.contains(region.id),
                  state(of: region, campaigns: campaigns, progress: progress).isRevealed else { return nil }
            return region.id
        }
    }

    /// Die Region, zu der ein Knoten gehört; für „Weiter“ und die Rückfahrt.
    public func region(containing nodeID: String, campaigns: [CampaignConfig]) -> WorldRegion? {
        regions.first { region in Self.campaign(of: region, in: campaigns)?.node(nodeID) != nil }
    }

    public static func campaign(of region: WorldRegion, in campaigns: [CampaignConfig]) -> CampaignConfig? {
        guard let id = region.campaign else { return nil }
        return campaigns.first { $0.id == id }
    }
}

// MARK: - Prüfung und Laden

public struct WorldIssue: Equatable, Sendable, CustomStringConvertible {
    public var region: String
    public var rule: Rule

    public enum Rule: Equatable, Sendable {
        case duplicateID
        case rectOutsideImage
        case overlaps(String)
        case unknownAfter(String)
        case afterNotEarlier(String)
        case firstNotFree
        case unknownCampaign(String)
        case duplicateNode(String)
        case aspectMismatch
        case aspectNotPositive
        case roadStops
        case roadOutsideImage
    }

    public init(region: String, rule: Rule) {
        self.region = region
        self.rule = rule
    }

    public var description: String {
        switch rule {
        case .duplicateID: "Region \(region) kommt mehrfach vor"
        case .rectOutsideImage: "Region \(region) liegt außerhalb des Weltbilds (0 bis 1)"
        case .overlaps(let other): "Region \(region) überdeckt Region \(other)"
        case .unknownAfter(let other): "Region \(region) folgt auf unbekannte Region \(other)"
        case .afterNotEarlier(let other): "Region \(region) folgt auf \(other), die erst später kommt"
        case .firstNotFree: "Die erste Region \(region) muss ohne Bedingung offen sein"
        case .unknownCampaign(let campaign): "Region \(region) verweist auf unbekannte Kampagne \(campaign)"
        case .duplicateNode(let node): "Knoten \(node) aus Region \(region) gibt es schon in einer anderen Region"
        case .aspectMismatch: "Region \(region): Ausschnitt hat nicht das Seitenverhältnis der Regionskarte"
        case .aspectNotPositive: "Weltbild \(region): Seitenverhältnis muss größer als 0 sein"
        case .roadStops: "Weg der Welt \(region): je Region ein aufsteigender Haltepunkt im Weg"
        case .roadOutsideImage: "Weg der Welt \(region) verlässt das Weltbild"
        }
    }
}

public enum WorldError: Error, Equatable, CustomStringConvertible {
    case resourceMissing(String)
    case unreadable(String)
    case invalid([WorldIssue])

    public var description: String {
        switch self {
        case .resourceMissing(let name): "Welt \(name) nicht gefunden"
        case .unreadable(let reason): "Welt nicht lesbar: \(reason)"
        case .invalid(let issues): issues.map(\.description).joined(separator: "\n")
        }
    }
}

extension WorldConfig {
    /// Seitenverhältnis jeder Regionskarte (`CampaignStyle.mapAspect` in der App).
    /// Eine Eigenschaft der Bilder, kein Balancewert.
    public static let regionMapAspect = 1.6
    /// Spielraum beim Vergleich der Seitenverhältnisse (Rundung der Anteile).
    static let aspectTolerance = 0.02

    public func issues(campaigns: [CampaignConfig]) -> [WorldIssue] {
        var found: [WorldIssue] = []
        if aspect <= 0 { found.append(.init(region: id, rule: .aspectNotPositive)) }
        var seen: [String] = []
        var nodes: [String] = []
        for (index, region) in regions.enumerated() {
            if seen.contains(region.id) { found.append(.init(region: region.id, rule: .duplicateID)) }
            let rect = region.rect
            if rect.x < 0 || rect.y < 0 || rect.width <= 0 || rect.height <= 0
                || rect.x + rect.width > 1 || rect.y + rect.height > 1 {
                found.append(.init(region: region.id, rule: .rectOutsideImage))
            }
            for other in regions.prefix(index) where other.rect.overlaps(rect) {
                found.append(.init(region: region.id, rule: .overlaps(other.id)))
            }
            if let after = region.after {
                if !regions.contains(where: { $0.id == after }) {
                    found.append(.init(region: region.id, rule: .unknownAfter(after)))
                } else if !seen.contains(after) {
                    found.append(.init(region: region.id, rule: .afterNotEarlier(after)))
                }
            }
            if index == 0, region.after != nil || region.purchase == true || region.expansion == true {
                found.append(.init(region: region.id, rule: .firstNotFree))
            }
            if let campaignID = region.campaign {
                if let campaign = campaigns.first(where: { $0.id == campaignID }) {
                    for node in campaign.nodes {
                        if nodes.contains(node.id) { found.append(.init(region: region.id, rule: .duplicateNode(node.id))) }
                        nodes.append(node.id)
                    }
                    // Match-Cut: Der Ausschnitt im Weltbild hat das Seitenverhältnis der Regionskarte.
                    let rectAspect = rect.width * aspect / rect.height
                    if aspect > 0, rect.height > 0, abs(rectAspect - Self.regionMapAspect) > Self.aspectTolerance {
                        found.append(.init(region: region.id, rule: .aspectMismatch))
                    }
                } else {
                    found.append(.init(region: region.id, rule: .unknownCampaign(campaignID)))
                }
            }
            seen.append(region.id)
        }
        if !road.isEmpty || !roadStops.isEmpty {
            let ascending = zip(roadStops, roadStops.dropFirst()).allSatisfy { $0 < $1 }
            if roadStops.count != regions.count || !ascending || (roadStops.first ?? 0) < 0
                || (roadStops.last ?? 0) >= road.count {
                found.append(.init(region: id, rule: .roadStops))
            }
            if road.contains(where: { !(0...1).contains($0.x) || !(0...1).contains($0.y) }) {
                found.append(.init(region: id, rule: .roadOutsideImage))
            }
        }
        return found
    }

    public static func load(from data: Data, campaigns: [CampaignConfig]) throws(WorldError) -> WorldConfig {
        let config: WorldConfig
        do {
            config = try JSONDecoder().decode(WorldConfig.self, from: data)
        } catch {
            throw .unreadable(String(describing: error))
        }
        let found = config.issues(campaigns: campaigns)
        if !found.isEmpty { throw .invalid(found) }
        return config
    }

    /// Die Welt aus den Paket-Ressourcen, geprüft gegen die gebauten Regionen.
    public static func bundled(campaigns: [CampaignConfig]) throws(WorldError) -> WorldConfig {
        let name = "world"
        guard let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Campaign")
        else { throw .resourceMissing(name) }
        let data: Data
        do { data = try Data(contentsOf: url) } catch { throw .unreadable(String(describing: error)) }
        return try load(from: data, campaigns: campaigns)
    }
}
