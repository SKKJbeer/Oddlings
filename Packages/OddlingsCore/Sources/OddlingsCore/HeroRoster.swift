import Foundation

/// Feste Figuren statt eines frei veränderbaren Avatars. Die Identität eines
/// Helden (Name, Volk, Porträt und Klasse) ist unveränderlich.
public enum HeroID: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case brokk, thora, durin, lyra, faelan, miriel, kharvok, nyxara, brynja, aelion

    public var race: Race {
        switch self {
        case .brokk, .thora, .durin, .kharvok, .brynja: .dwarves
        case .lyra, .faelan, .miriel, .nyxara, .aelion: .elves
        }
    }

    public var name: String {
        switch self {
        case .brokk: "Brokk"
        case .thora: "Thora"
        case .durin: "Durin"
        case .lyra: "Lyra"
        case .faelan: "Faelan"
        case .miriel: "Miriel"
        case .kharvok: "Kharvok"
        case .nyxara: "Nyxara"
        case .brynja: "Brynja"
        case .aelion: "Aelion"
        }
    }

    public var title: String {
        switch self {
        case .brokk: "Wächter"
        case .thora: "Schmiedin"
        case .durin: "Runenmeister"
        case .lyra: "Waldläuferin"
        case .faelan: "Arkanist"
        case .miriel: "Mondhüterin"
        case .kharvok: "Glutbrecher"
        case .nyxara: "Schattenweberin"
        case .brynja: "Schildmaid"
        case .aelion: "Sturmrufer"
        }
    }

    public var portrait: String {
        switch self {
        case .brokk: "dwarf-1"
        case .thora: "dwarf-2"
        case .durin: "dwarf-3"
        case .lyra: "elf-1"
        case .faelan: "elf-2"
        case .miriel: "elf-3"
        case .kharvok: "dwarf-4"
        case .nyxara: "elf-4"
        case .brynja: "dwarf-5"
        case .aelion: "elf-5"
        }
    }

    /// Alte Spielstände hatten nur Volk und Porträt. Die Zuordnung bewahrt den
    /// bisherigen Charakter, ohne alte frei eingegebene Namen zu übernehmen.
    public static func legacy(race: Race, portrait: String?) -> HeroID {
        if let portrait, let match = allCases.first(where: { $0.portrait == portrait && $0.race == race }) {
            return match
        }
        return race == .dwarves ? .brokk : .lyra
    }
}

/// Eine Heldenfähigkeit kann drei individuelle Fertigkeiten besitzen. Jede
/// Fertigkeit verbessert ein konkretes Feld derselben Fähigkeit über fünf Stufen.
public struct HeroSkill: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var description: String
    public var field: AbilityField
    /// Faktoren für Stufe II bis V; Stufe I ist immer 1,0.
    public var multipliers: [Double]

    public init(id: String, name: String, description: String, field: AbilityField, multipliers: [Double]) {
        self.id = id
        self.name = name
        self.description = description
        self.field = field
        self.multipliers = multipliers
    }

    public var maxLevel: Int { multipliers.count + 1 }

    public func factor(at level: Int) -> Double {
        guard level > 1, level <= maxLevel else { return 1 }
        return multipliers[level - 2]
    }
}

/// Inhalt und Balance eines festen Helden. Zahlen und Fähigkeitstexte stehen
/// in heroes.json; UI und Simulation lesen dieselbe Definition.
public struct HeroDefinition: Codable, Equatable, Sendable, Identifiable {
    public var id: HeroID
    public var name: String
    public var title: String
    public var race: Race
    public var portrait: String
    public var unlockStars: Int
    public var role: String
    public var description: String
    public var ability: AbilityConfig
    public var skills: [HeroSkill]

    public init(id: HeroID, name: String, title: String, race: Race, portrait: String,
                unlockStars: Int, role: String, description: String, ability: AbilityConfig,
                skills: [HeroSkill]) {
        self.id = id
        self.name = name
        self.title = title
        self.race = race
        self.portrait = portrait
        self.unlockStars = unlockStars
        self.role = role
        self.description = description
        self.ability = ability
        self.skills = skills
    }
}

/// Gespeicherte Meisterschaft eines einzelnen Helden. Skill-Level werden pro
/// Held separat geführt; ein Wechsel des Helden setzt nichts zurück.
public struct HeroProgress: Codable, Equatable, Sendable {
    public var heroID: HeroID
    public var levels: [String: Int]

    public init(heroID: HeroID, levels: [String: Int] = [:]) {
        self.heroID = heroID
        self.levels = levels
    }

    public func level(of skillID: String) -> Int { levels[skillID] ?? 1 }
}

/// Der Heldenkatalog und die Meisterschaftsökonomie. Alle Belohnungen, Kosten
/// und Fähigkeitswerte werden geprüft, bevor sie in einer Mission wirksam sind.
public struct HeroTable: Codable, Equatable, Sendable {
    public var heroes: [HeroDefinition]
    public var winPoints: Int
    public var newStarPoints: Int
    public var maxPoints: Int
    /// Kosten für Stufe II, III, IV und V.
    public var upgradeCosts: [Int]

    public init(heroes: [HeroDefinition], winPoints: Int, newStarPoints: Int,
                maxPoints: Int, upgradeCosts: [Int]) {
        self.heroes = heroes
        self.winPoints = winPoints
        self.newStarPoints = newStarPoints
        self.maxPoints = maxPoints
        self.upgradeCosts = upgradeCosts
    }

    public func hero(_ id: HeroID) -> HeroDefinition? { heroes.first { $0.id == id } }

    public func unlocked(stars: Int) -> [HeroDefinition] {
        heroes.filter { $0.unlockStars <= stars }
    }

    public func isUnlocked(_ id: HeroID, stars: Int) -> Bool {
        hero(id).map { $0.unlockStars <= stars } ?? false
    }

    public func progress(for id: HeroID, in values: [HeroProgress]) -> HeroProgress {
        values.first { $0.heroID == id } ?? HeroProgress(heroID: id)
    }

    public func level(of skillID: String, for id: HeroID, in values: [HeroProgress]) -> Int {
        guard let definition = hero(id), let skill = definition.skills.first(where: { $0.id == skillID }) else { return 1 }
        return min(skill.maxLevel, max(1, progress(for: id, in: values).level(of: skillID)))
    }

    public func costToUpgrade(skillID: String, for id: HeroID, in values: [HeroProgress]) -> Int? {
        guard let definition = hero(id), let skill = definition.skills.first(where: { $0.id == skillID }) else { return nil }
        let current = level(of: skillID, for: id, in: values)
        guard current < skill.maxLevel, current - 1 < upgradeCosts.count else { return nil }
        return upgradeCosts[current - 1]
    }

    /// Gibt Meisterschaftsfunken für einen Sieg und erstmals erreichte Sterne.
    @discardableResult
    public func credit(won: Bool, starsBefore: Int, starsAfter: Int, points: inout Int) -> Int {
        guard won else { return 0 }
        let before = points
        points = min(maxPoints, points + winPoints + max(0, starsAfter - starsBefore) * newStarPoints)
        return points - before
    }

    /// Eine Stufe kostet Funken und gehört ausschließlich diesem Helden.
    @discardableResult
    public func upgrade(skillID: String, for id: HeroID, stars: Int,
                        points: inout Int, progress: inout [HeroProgress]) -> Bool {
        guard isUnlocked(id, stars: stars),
              let cost = costToUpgrade(skillID: skillID, for: id, in: progress),
              points >= cost,
              let definition = hero(id),
              let skill = definition.skills.first(where: { $0.id == skillID }) else { return false }
        points -= cost
        let current = level(of: skillID, for: id, in: progress)
        let next = current + 1
        if let index = progress.firstIndex(where: { $0.heroID == id }) {
            progress[index].levels[skillID] = next
        } else {
            progress.append(HeroProgress(heroID: id, levels: [skillID: next]))
        }
        return true
    }

    /// Alte oder manipulierte Werte werden pro Skill begrenzt; ein unbekannter
    /// Skill darf weder einen anderen Helden noch den Spielstand beschädigen.
    public func normalized(_ values: [HeroProgress]) -> [HeroProgress] {
        var result: [HeroProgress] = []
        for entry in values where result.allSatisfy({ $0.heroID != entry.heroID }) {
            guard let definition = hero(entry.heroID) else { continue }
            var clean: [String: Int] = [:]
            for skill in definition.skills {
                if let level = entry.levels[skill.id] {
                    clean[skill.id] = min(skill.maxLevel, max(1, level))
                }
            }
            result.append(HeroProgress(heroID: entry.heroID, levels: clean))
        }
        return result
    }

    /// Alle zehn Portraits müssen eindeutig dem festen Heldenkatalog zugeordnet sein.
    public func issues(campaign: CampaignConfig?) -> [ConfigIssue] { issues(campaigns: campaign.map { [$0] }) }

    /// Mit allen Regionen der Welt (D-367); ohne Liste wird nichts gegen Knoten geprüft.
    public func issues(campaigns: [CampaignConfig]? = nil) -> [ConfigIssue] {
        var found: [ConfigIssue] = []
        if heroes.count != HeroID.allCases.count {
            found.append(.init(field: "heroes", rule: .wrongCount))
        }
        for id in HeroID.allCases where heroes.filter({ $0.id == id }).count != 1 {
            found.append(.init(field: "heroes.\(id.rawValue)", rule: .missingHero))
        }
        for (index, hero) in heroes.enumerated() {
            let field = "heroes.\(index)"
            if hero.name != hero.id.name || hero.title != hero.id.title || hero.race != hero.id.race
                || hero.portrait != hero.id.portrait {
                found.append(.init(field: field, rule: .heroIdentityMismatch))
            }
            if hero.unlockStars < 0 { found.append(.init(field: "\(field).unlockStars", rule: .mustNotBeNegative)) }
            if let campaigns, hero.unlockStars > campaigns.maximumStars {
                found.append(.init(field: "\(field).unlockStars", rule: .starsAboveMaximum))
            }
            found += hero.ability.issues(field: "\(field).ability")
            if hero.skills.count != 3 { found.append(.init(field: "\(field).skills", rule: .wrongSkillCount)) }
            for (skillIndex, skill) in hero.skills.enumerated() {
                let key = "\(field).skills.\(skillIndex)"
                if !Self.validID(skill.id) { found.append(.init(field: "\(key).id", rule: .invalidID)) }
                if hero.skills[..<skillIndex].contains(where: { $0.id == skill.id }) {
                    found.append(.init(field: "\(key).id", rule: .duplicateID))
                }
                if !hero.ability.has(skill.field) {
                    found.append(.init(field: "\(key).field", rule: .fieldNotInAbility))
                }
                if skill.multipliers.count != 4 {
                    found.append(.init(field: "\(key).multipliers", rule: .wrongLevelCount))
                }
                var previous = 1.0
                for (level, factor) in skill.multipliers.enumerated() {
                    if !(factor > 0) { found.append(.init(field: "\(key).multipliers.\(level)", rule: .mustBePositive)) }
                    if skill.field.lowerIsBetter ? !(factor < previous) : !(factor > previous) {
                        found.append(.init(field: "\(key).multipliers.\(level)", rule: .levelNotStronger))
                    }
                    previous = factor
                }
            }
        }
        if winPoints < 0 { found.append(.init(field: "winPoints", rule: .mustNotBeNegative)) }
        if !(newStarPoints > 0) { found.append(.init(field: "newStarPoints", rule: .mustBePositive)) }
        if !(maxPoints > 0) || maxPoints > 100_000 { found.append(.init(field: "maxPoints", rule: .mustBePositive)) }
        if upgradeCosts.count != 4 { found.append(.init(field: "upgradeCosts", rule: .wrongLevelCount)) }
        for (index, cost) in upgradeCosts.enumerated() where !(cost > 0) {
            found.append(.init(field: "upgradeCosts.\(index)", rule: .mustBePositive))
        }
        return found
    }

    private static func validID(_ id: String) -> Bool {
        !id.isEmpty && id.count <= 32 && id.unicodeScalars.allSatisfy {
            ("a"..."z").contains($0) || ("0"..."9").contains($0) || $0 == "-"
        }
    }

    public static func load(from data: Data, campaign: CampaignConfig?) throws(ConfigError) -> HeroTable {
        try load(from: data, campaigns: campaign.map { [$0] })
    }

    public static func load(from data: Data, campaigns: [CampaignConfig]? = nil) throws(ConfigError) -> HeroTable {
        let table: HeroTable
        do { table = try JSONDecoder().decode(HeroTable.self, from: data) }
        catch { throw .unreadable(String(describing: error)) }
        let found = table.issues(campaigns: campaigns)
        if !found.isEmpty { throw .invalid(found) }
        return table
    }

    public static func bundled(campaign: CampaignConfig?) throws(ConfigError) -> HeroTable {
        try bundled(campaigns: campaign.map { [$0] })
    }

    public static func bundled(campaigns: [CampaignConfig]? = nil) throws(ConfigError) -> HeroTable {
        guard let url = Bundle.module.url(forResource: "heroes", withExtension: "json", subdirectory: "Balance")
        else { throw .resourceMissing("heroes") }
        let data: Data
        do { data = try Data(contentsOf: url) } catch { throw .unreadable(String(describing: error)) }
        return try load(from: data, campaigns: campaigns)
    }
}

/// Eine Fähigkeit mit den aktuellen Fertigkeitsstufen. Die Simulationsregeln
/// bleiben unverändert und erhalten nur die fertig berechnete AbilityConfig.
extension HeroDefinition {
    public func ability(progress: [HeroProgress]) -> AbilityConfig {
        var result = ability
        for skill in skills {
            let level = min(skill.maxLevel, max(1, progress.first(where: { $0.heroID == id })?.level(of: skill.id) ?? 1))
            result.scale(skill.field, by: skill.factor(at: level))
        }
        return result
    }
}


extension BalanceConfig {
    /// Volkspassive (Turmwerte) plus die feste aktive Fähigkeit des gewählten
    /// Helden. Der Kampf sieht weiterhin nur eine fertige BalanceConfig.
    public func applying(hero: HeroDefinition, progress: [HeroProgress]) -> BalanceConfig {
        var config = self
        config.ability = hero.ability(progress: progress)
        return config
    }
}
