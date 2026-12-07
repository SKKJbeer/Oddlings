import OddlingsCore

/// Texte der Kampagnenkarte. Namen und Lehrsätze stehen in 05 (Region 1); wo 05
/// keinen Namen nennt, heißt die Mission nach ihrer Nummer, bis Steffen Namen
/// festlegt (07: Namen im Entwurf sind Platzhalter).
enum CampaignTexts {
    static let regionName = "Flüsterwald"
    static let regionLabel = "Region 1"
    static let start = "Starten"
    static let again = "Nochmal spielen"
    /// Zurück auf die Weltkarte (W-1); ohne Welt führt derselbe Knopf ins Menü.
    static let back = "Welt"

    /// Stufe auf der Missionstafel (A-10).
    static func stage(_ stage: MissionStage) -> String {
        switch stage {
        case .normal: "Normal"
        case .veteran: "Veteran"
        }
    }

    static func race(_ race: Race) -> String {
        switch race {
        case .dwarves: "Zwerge"
        case .elves: "Elfen"
        }
    }

    /// Eine Zeile, was das Volk tut (r-4-voelker.md, Bedienung). Ohne Zahlen:
    /// Die stehen in races.json und ändern sich mit dem Spieltest.
    static func raceDetail(_ race: Race?) -> String {
        switch race {
        case .dwarves: "Bollwerk: eine Mauer hält die Gegner auf. Wachtürme kosten weniger."
        case .elves: "Mondmal: Markierte nehmen mehr Schaden. Sporentürme reichen weiter."
        case nil: "Ohne Volk wirfst du den Steinregen."
        }
    }

    static func name(_ id: String) -> String {
        switch id {
        case "m1": "Mission 1"
        case "m2": "Mission 2"
        case "m3": "Mission 3"
        case "m4": "Mission 4"
        case "m5a": "Sumpfpfad"
        case "m6a": "Sumpfpfad II"
        case "m5b": "Ruinen"
        case "m6b": "Ruinen II"
        case "m7": "Der Moorkönig"
        case "n1": "Nebenmission 1"
        case "n2": "Nebenmission 2"
        default: id
        }
    }

    /// Kennung im Knoten der Karte: Nummer mit Buchstabe („5a“). Der Name steht in
    /// der Tafel daneben; im Kreis lief „Sumpfpfad II“ über Kreis und Nachbarn (0.58.1).
    static func short(_ id: String) -> String {
        switch id {
        case "n1": "N1"
        case "n2": "N2"
        default: id.dropFirst().uppercased()
        }
    }

    static func kind(_ kind: CampaignNodeKind) -> String {
        switch kind {
        case .main: "Hauptmission"
        case .side: "Nebenmission"
        case .boss: "Bossmission"
        }
    }

    /// Spalte „Lehrt" aus 05.
    static func lesson(_ id: String) -> String {
        switch id {
        case "m1": "Das Grundspiel: Türme gegen Plünderer und Flitzer."
        case "m2": "Ernten oder verteidigen."
        case "m3": "Vertiefen statt verbreitern."
        case "m4": "Aktiv eingreifen, zähe Ziele."
        case "m5a", "m6a": "Der Sumpf schickt Flitzer."
        case "m5b", "m6b": "Die Ruinen schicken Panzerbestien."
        case "m7": "Alles zusammen gegen den Moorkönig."
        case "n1": "Der Weg von Mission 1, neu gelegt. Zwei Türme müssen reichen."
        case "n2": "Der Pilzhain mit neuem Weg. Gold gibt nur die Bank."
        default: "Eine Sonderregel für den zweiten Durchgang."
        }
    }

    static func novelty(_ novelty: CampaignNovelty?) -> String? {
        switch novelty {
        case .basics: "Wachturm, Blitzturm, Sporenturm"
        case .bank: "Neu: Zwergenbank"
        case .upgrades: "Neu: Aufwerten und Zielwahl"
        case .armor: "Neu: gepanzerte Panzerbestie"
        case .specializations: "Neu: Spezialisierungen"
        case .boss: "Neu: der Boss des Flüsterwalds"
        case .specialRule: "Neu: Sonderregel"
        case nil: nil
        }
    }

    /// Sonderregel einer Nebenmission in einer Zeile (D-320, D-321). Sie ersetzt
    /// in der Tafel das allgemeine „Neu: Sonderregel“.
    static func rule(_ rule: SpecialRule?) -> String? {
        switch rule {
        case .twoTowers: "Nur Wachturm und Sporenturm"
        case .emptyPurse: "Gegner bringen kein Gold"
        case nil: nil
        }
    }

    static func bannerName(_ id: String) -> String {
        switch id {
        case "banner-n1": "Zwei Türme"
        case "banner-n2": "Leere Kasse"
        default: id
        }
    }

    /// Tafel einer Nebenmission: welches Banner der erste Sieg bringt oder brachte.
    static func bannerLine(_ id: String, owned: Bool) -> String {
        owned ? "Banner „\(bannerName(id))“ errungen" : "Erster Sieg: Banner „\(bannerName(id))“"
    }

    /// Ergebnistafel beim ersten Sieg (D-324).
    static func bannerWon(_ id: String) -> String { "Neues Banner: „\(bannerName(id))“" }

    static func status(_ state: CampaignNodeState, totalStars: Int) -> String {
        switch state {
        case .completed: "Gewonnen"
        case .open: "Bereit"
        case .inPreparation: "In Arbeit: kommt mit einem der nächsten Bauten"
        case .locked(.after(let missing)): "Erst nach \(missing.map(name).joined(separator: " oder "))"
        case .locked(.stars(let needed)): "Ab \(needed) Sternen, du hast \(totalStars)"
        }
    }

    static func stars(_ count: Int, of total: Int) -> String { "\(count) von \(total) Sternen" }

    /// Für VoiceOver und die Oberflächentests: was der Knoten zeigt, in Worten.
    static func accessibilityValue(_ state: CampaignNodeState) -> String {
        switch state {
        case .completed(let stars): "gewonnen, \(stars) von \(StarRating.maximum) Sternen"
        case .open: "offen"
        case .inPreparation: "in Arbeit"
        case .locked: "gesperrt"
        }
    }
}
