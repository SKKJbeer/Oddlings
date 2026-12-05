import Foundation

/// Rein kosmetische Slots. Die Auswahl verändert niemals Werte der Simulation.
public struct AvatarAppearance: Codable, Equatable, Sendable {
    public var hair: String?
    public var headwear: String?
    public var armor: String?
    public var emblem: String?
    public var background: String?

    public init(hair: String? = nil, headwear: String? = nil, armor: String? = nil,
                emblem: String? = nil, background: String? = nil) {
        self.hair = Self.valid(hair)
        self.headwear = Self.valid(headwear)
        self.armor = Self.valid(armor)
        self.emblem = Self.valid(emblem)
        self.background = Self.valid(background)
    }

    private static func valid(_ value: String?) -> String? {
        guard let value, !value.isEmpty, value.count <= 40,
              value.unicodeScalars.allSatisfy({
                  ("a"..."z").contains($0) || ("0"..."9").contains($0) || $0 == "-"
              }) else { return nil }
        return value
    }
}

/// Der Avatar des Spielers (R-5, D-063): einmal am Anfang aufgebaut, danach
/// gesetzt. Das Volk bestimmt die Mission über `RaceTable`; Name und Porträt
/// sind nur Identität und erreichen die Simulation nie.
public struct Avatar: Codable, Equatable, Sendable {
    /// Länger passt nicht ins Avatarschild im Querformat des kleinsten iPhones.
    public static let maxNameLength = 16
    public static let maxPortraitLength = 32

    public let heroID: HeroID
    public let race: Race
    public let name: String
    /// Feste Porträtkennung, gehört unveränderlich zum Helden.
    public let portrait: String
    /// Meisterschaftsfunken werden nur für Helden-Fertigkeiten ausgegeben.
    public var masteryPoints: Int = 0
    /// Skill-Stufen bleiben je Held erhalten, auch wenn ein anderer Held aktiv ist.
    public var heroProgress: [HeroProgress] = []
    /// Bereits besessene Figuren bleiben nach einem Update freigeschaltet,
    /// auch wenn ihr neuer Kampagnen-Sternschwellenwert noch nicht erreicht ist.
    public var unlockedHeroes: [HeroID] = []
    /// Gewählte Seite je Talentreihe (R-6). Was gilt, entscheidet erst der Rang
    /// (`AvatarRank.effective`); fehlende Reihen stehen auf A.
    public var talents: [TalentSide] = []
    /// Mehr Reihen kennt kein Volk; was länger ist, kommt nicht aus dieser App.
    public static let maxTalentRows = 8
    /// Angelegte Stücke je Platz (R-7). Ob sie gelten, entscheidet erst die
    /// Tabelle mit dem Fortschritt (`EquipmentTable.effective`).
    public var equipment = EquipmentLoadout()
    /// Erz und geschmiedete Stufen (R-7b).
    public var forge = ForgeState()

    /// Nur gültige Werte: ein Name, den `validName` annimmt, und eine Kennung,
    /// die `isValidPortrait` annimmt. Sonst `nil`.
    public init(heroID: HeroID) {
        self.heroID = heroID
        race = heroID.race
        name = heroID.name
        portrait = heroID.portrait
        unlockedHeroes = [heroID]
    }

    /// Kompatibilitätsinitialisierer für alte Spielstände und bestehende Tests.
    /// Neue Spieler müssen einen festen HeroID wählen und können Namen/Bilder
    /// nicht selbst kombinieren.
    public init?(race: Race, name: String, portrait: String) {
        guard let name = Self.validName(name), Self.isValidPortrait(portrait) else { return nil }
        let fixed = HeroID.legacy(race: race, portrait: portrait)
        heroID = fixed
        self.race = fixed.race
        self.name = fixed.name
        self.portrait = fixed.portrait
        unlockedHeroes = [fixed]
    }

    /// Getrimmt, 1 bis `maxNameLength` Zeichen, keine Steuerzeichen. Der Name
    /// kommt aus einem Textfeld oder aus einer Datei, beides von außen.
    public static func validName(_ raw: String) -> String? {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= maxNameLength else { return nil }
        let forbidden = CharacterSet.controlCharacters.union(.illegalCharacters).union(.newlines)
        guard name.unicodeScalars.allSatisfy({ !forbidden.contains($0) }) else { return nil }
        return name
    }

    /// Kleinbuchstaben, Ziffern und Bindestrich: Die Kennung wird zum Bildnamen.
    public static func isValidPortrait(_ id: String) -> Bool {
        !id.isEmpty && id.count <= maxPortraitLength
            && id.unicodeScalars.allSatisfy { ("a"..."z").contains($0) || ("0"..."9").contains($0) || $0 == "-" }
    }

    /// Rein kosmetische Erscheinung. Kennungen sind bewusst nur Daten und erreichen die Simulation nie.
    public var appearance: AvatarAppearance = AvatarAppearance()

    /// Decodieren geht durch dieselbe Prüfung wie das Anlegen.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fixedID = (try? container.decodeIfPresent(String.self, forKey: .heroID)) ?? nil
        let valid: Avatar
        if let fixedID, let heroID = HeroID(rawValue: fixedID) {
            valid = Avatar(heroID: heroID)
        } else {
            let race = try container.decode(Race.self, forKey: .race)
            let name = try container.decode(String.self, forKey: .name)
            let portrait = try container.decode(String.self, forKey: .portrait)
            guard let legacy = Avatar(race: race, name: name, portrait: portrait) else {
                throw DecodingError.dataCorruptedError(forKey: .name, in: container, debugDescription: "ungültiger Avatar")
            }
            valid = legacy
        }
        var result = valid
        result.talents = Self.validTalents((try? container.decodeIfPresent([String].self, forKey: .talents)) ?? nil)
        result.equipment = (try? container.decodeIfPresent(EquipmentLoadout.self, forKey: .equipment)) ?? nil
            ?? EquipmentLoadout()
        result.forge = (try? container.decodeIfPresent(ForgeState.self, forKey: .forge)) ?? nil ?? ForgeState()
        result.appearance = (try? container.decodeIfPresent(AvatarAppearance.self, forKey: .appearance)) ?? nil ?? AvatarAppearance()
        result.masteryPoints = max(0, (try? container.decodeIfPresent(Int.self, forKey: .masteryPoints)) ?? nil ?? 0)
        result.heroProgress = (try? container.decodeIfPresent([HeroProgress].self, forKey: .heroProgress)) ?? nil ?? []
        let savedUnlocks = (try? container.decodeIfPresent([String].self, forKey: .unlockedHeroes)) ?? nil ?? []
        result.unlockedHeroes = HeroID.allCases.filter {
            $0 == result.heroID || savedUnlocks.contains($0.rawValue)
        }
        self = result
    }

    /// Eine kaputte Talentwahl kostet nur die Wahl, nie den Avatar: Sie ist
    /// jederzeit neu zu treffen, Name und Volk nicht.
    static func validTalents(_ raw: [String]?) -> [TalentSide] {
        guard let raw, raw.count <= maxTalentRows else { return [] }
        let sides = raw.compactMap(TalentSide.init(rawValue:))
        return sides.count == raw.count ? sides : []
    }
}
