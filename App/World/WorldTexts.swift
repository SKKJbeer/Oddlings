import OddlingsCore

/// Alles, was die Weltkarte sagt (W-1). Namen und Bosse aus dem Konzept
/// region-2-und-weltkarte.md, Abschnitt 1.2.
enum WorldTexts {
    static let back = "Menü"
    static let worldButton = "Welt"
    static let newRegion = "Neue Region"
    static let comingSoon = "Bald"
    static let skipHint = "Tippen zum Überspringen"
    static let close = "Schließen"

    /// Zeile für den Test (D-570): „hinein: 96 Bilder, 58 fps, längstes 41 ms, über 25 ms 2, über 50 ms 0“.
    static func flightStats(_ name: String, _ stats: FrameStats) -> String {
        "\(name): \(stats.frames) Bilder, \(Int(stats.averageFPS.rounded())) fps, längstes \(Int(stats.worstMS.rounded())) ms, über 25 ms \(stats.stutters), über 50 ms \(stats.hitches)"
    }

    /// Tafel am Gerät (Schalter „Bildrate“), im Ton der Kampfanzeige (D-303):
    /// „Flug hinein · 58 fps · Ruckler 0, längstes 41 ms“.
    static func flightMeter(_ name: String, _ stats: FrameStats) -> String {
        "Flug \(name) · \(Int(stats.averageFPS.rounded())) fps · Ruckler \(stats.hitches), längstes \(Int(stats.worstMS.rounded())) ms"
    }

    static func name(_ region: String) -> String {
        switch region {
        case "r1": "Flüsterwald"
        case "r2": "Eisengipfel"
        case "r3": "Sturmklamm"
        case "r4": "Glutschlund"
        case "r5": "Mondsee"
        default: region
        }
    }

    static func boss(_ region: String) -> String {
        switch region {
        case "r1": "Moorkönig"
        case "r2": "Frostwyrm"
        case "r3": "Klammkoloss"
        case "r4": "Schmiedeherr"
        case "r5": "Mondhexe"
        default: ""
        }
    }

    /// Was dort wartet, in einem Satz: Lust machen, nichts verkaufen (Säule 5, E13).
    static func teaser(_ region: String) -> String {
        switch region {
        case "r1": "Wald und Sumpf. Hier lernst du, was jeder Turm kann."
        case "r2": "Pässe, Klippen und Schnee. Schattenflieger kommen über die Gipfel."
        case "r3": "Eine Schlucht im Gewitter, in der sich die Wege ändern."
        case "r4": "Feuer unter dem Berg."
        case "r5": "Spiegelwasser und Inseln."
        default: ""
        }
    }

    static func lock(_ reason: WorldLockReason) -> String {
        switch reason {
        case .after(let region): "Nach dem Sieg über den \(boss(region))"
        case .expansion: "Kommt später als Erweiterung"
        }
    }

    static let soonDetail = "Die Wolken sind fort. Die Missionen kommen mit dem nächsten Update."

    /// Kurz auf dem Schild über der Region.
    static func plate(_ state: WorldRegionState) -> String {
        switch state {
        case .open(let stars, let maximum), .completed(let stars, let maximum): "\(stars) / \(maximum)"
        case .comingSoon: comingSoon
        case .locked: ""
        }
    }

    /// Für VoiceOver und die Oberflächentests (`world.region.<id>`).
    static func accessibilityValue(_ state: WorldRegionState) -> String {
        switch state {
        case .open(let stars, let maximum): "offen, \(stars) von \(maximum) Sternen"
        case .completed(let stars, let maximum): "erobert, \(stars) von \(maximum) Sternen"
        case .comingSoon: "bald"
        case .locked(let reason): "gesperrt, \(lock(reason))"
        }
    }

    static func stars(_ count: Int, of total: Int) -> String { "\(count) von \(total) Sternen" }
}
