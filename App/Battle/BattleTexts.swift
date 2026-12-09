import Foundation
import OddlingsCore

/// Alle Texte der Mission an einer Stelle, damit eine spätere Übersetzung
/// nur hier ansetzt.
enum BattleTexts {
    static func name(_ kind: TowerKind) -> String {
        switch kind {
        case .watch: "Wachturm"
        case .lightning: "Blitzturm"
        case .spore: "Sporenturm"
        case .bank: "Zwergenbank"
        }
    }

    static func rejection(_ reason: Rejection) -> String {
        switch reason {
        case .notEnoughGold: "Zu wenig Gold"
        case .cellOccupied: "Feld belegt"
        case .tooCloseToPath: "Zu nah am Weg"
        case .outsideZone: "Hier ist kein Bauplatz"
        case .outsideMap: "Außerhalb der Karte"
        case .unknownTower: "Turm nicht gefunden"
        case .noWaveLeft: "Keine Welle mehr"
        case .abilityNotReady: "Noch nicht bereit"
        case .notOnPath: "Nur auf den Weg"
        case .noAbility: "Hier nicht verfügbar"
        case .limitReached: "Höchstzahl erreicht"
        case .notUpgradable: "Nicht weiter aufwertbar"
        case .targetModeLocked: "Zielwahl ab Stufe 2"
        }
    }

    static let build = "Bauen"
    static func ability(_ kind: AbilityKind) -> String {
        switch kind {
        case .stoneRain: "Steinregen"
        case .bulwark: "Bollwerk"
        case .moonMark: "Mondmal"
        }
    }

    /// Für VoiceOver und die Oberflächentests: Der Knopf sagt, was er gerade kann.
    static func abilityState(ready: Bool, aiming: Bool, charge: Double) -> String {
        if aiming { return "Ziel auf den Weg tippen" }
        if ready { return "bereit" }
        return "lädt, \(Int((charge * 100).rounded(.down))) Prozent"
    }
    static let back = "Zurück"
    static let pause = "Pause"
    static let resume = "Weiter"
    static let again = "Nochmal"
    static let restart = "Neu starten"
    static let won = "Sieg"
    static let lost = "Niederlage"
    static let paused = "Angehalten"
    /// Pausentafel nach einem Neustart der App (P2-2).
    static let resumed = "Hier warst du stehen geblieben."
    static let restartedAfterUpdate = "Die Mission hat sich mit einem Update geändert und beginnt neu."
    static let restartedAfterDamage = "Der gesicherte Stand war beschädigt. Die Mission beginnt neu."
    static func speed(_ factor: Int) -> String { "\(factor)×" }
    static func lives(_ lives: Int) -> String { "\(lives) Leben" }
    static func gold(_ gold: Int) -> String { "\(gold) Gold" }
    static func wave(_ wave: Int, of count: Int) -> String { "Welle \(wave)/\(count)" }
    static func callWave(in seconds: Int) -> String { "Nächste Welle · \(seconds) s" }
    static func result(lives: Int, of total: Int) -> String { "Festung hält mit \(lives) von \(total) Leben" }
    static let resultLost = "Die Festung ist gefallen"
    static func sell(refund: Int) -> String { "Verkaufen +\(refund)" }
    static func price(_ cost: Int) -> String { "\(cost) Gold" }

    // MARK: Oberfläche UI 01

    /// Eine Zeile Rolle und eine Zeile Zusammenspiel für die Infotafel
    /// (07-ui-ux.md, „Turm antippen“). Rollen aus 02-combat-and-towers.md.
    static func role(_ kind: TowerKind) -> String {
        switch kind {
        case .watch: "Ein Ziel, zuverlässig"
        case .lightning: "Springt durch Gruppen"
        case .spore: "Verlangsamt alles im Kreis"
        case .bank: "Zahlt Gold, kämpft nicht"
        }
    }

    static func combo(_ kind: TowerKind) -> String {
        switch kind {
        case .watch: "Schießt länger auf Verlangsamte"
        case .lightning: "Stark, wo Sporen Gruppen stauen"
        case .spore: "Macht Blitze stärker"
        case .bank: "Früh gebaut, zahlt sie am meisten"
        }
    }

    // MARK: Zwergenbank und frühes Rufen (P2-5)

    /// Ertrag in einer Zeile, Zahlen aus der Missionsdatei.
    static func bankIncome(_ bank: BankConfig) -> String {
        "Ab \(seconds(bank.delay)) s alle \(seconds(bank.interval)) s +\(bank.payout), bis \(bank.cap) Gold"
    }
    /// Die eigentliche Entscheidung (07, „Zwergenbank“), in Worten beim Kauf.
    static func bankWarning(cost: Int) -> String { "\(cost) Gold fehlen dir vorerst." }
    static func bankPaid(_ paid: Int, of cap: Int) -> String { "Ausgezahlt \(paid) von \(cap) Gold" }
    static let bankEmpty = "Leer. Verkaufen gibt den Platz frei."
    static let bankEmptyTag = "leer"
    static func limit(_ standing: Int, of limit: Int) -> String { "\(standing)/\(limit)" }
    static func limitReached(_ limit: Int) -> String { "Höchstens \(limit) Banken" }
    static func gain(_ gold: Int) -> String { "+\(gold)" }
    static func callWave(in seconds: Int, bonus: Int) -> String {
        bonus > 0 ? "\(callWave(in: seconds)) · +\(bonus) Gold" : callWave(in: seconds)
    }
    static func earlyBonus(_ gold: Int) -> String { "Früh gerufen: +\(gold) Gold" }

    /// 20.0 → „20“, 2.5 → „2,5“: Sekunden, wie man sie spricht.
    static func seconds(_ value: Double) -> String {
        let tenths = Int((value * 10).rounded())
        return tenths % 10 == 0 ? "\(tenths / 10)" : "\(tenths / 10),\(abs(tenths % 10))"
    }

    // MARK: Aufwerten und Zielwahl (P2-6)

    /// Name mit Stufe, wie auf dem Schild am Turm: „Wachturm II“.
    static func name(_ kind: TowerKind, level: Int) -> String { level >= 2 ? "\(name(kind)) \(levelTag(level))" : name(kind) }
    /// Schild am Turm; Stufe 3 ist die Spezialisierung (P3-1).
    static func levelTag(_ level: Int) -> String { level >= 3 ? "III" : "II" }

    // MARK: Spezialisierungen (P3-1, D-077)

    /// Name auf der Tafel: der Turm heißt dann so, wie er spezialisiert ist.
    static func name(_ specialization: Specialization) -> String {
        switch specialization {
        case .volley: "Salve"
        case .stormCrown: "Gewitterkrone"
        case .bogHeart: "Moorherz"
        case .falconHold: "Falkenhorst"
        case .sparkColumn: "Funkensäule"
        case .rot: "Fäulnis"
        }
    }
    /// Ein Satz, was sie bringt, beim ersten Tippen auf der Tafel.
    static func effect(_ specialization: Specialization) -> String {
        switch specialization {
        case .volley: "Trifft zwei Ziele je Schuss."
        case .stormCrown: "Springt öfter und weiter."
        case .bogHeart: "Größerer Kreis, bremst stärker."
        case .falconHold: "Sieht weit, durchschlägt Rüstung."
        case .sparkColumn: "Schwerer Schlag, springt einmal."
        case .rot: "Gebremste nehmen mehr Schaden."
        }
    }
    static let specialize = "Spezialisieren"
    /// Zwei zur Wahl (P3-3, S15).
    static let chooseSpecialization = "Wähle eine Spezialisierung."
    static let chooseOneStar = "Tippe einen Stern an."
    static func specializeDrops(_ other: Specialization) -> String { "\(name(other)) entfällt endgültig." }
    /// Anfangsbuchstabe auf dem Stern und später am Turmschild (07).
    static func initial(_ specialization: Specialization) -> String { String(name(specialization).prefix(1)) }
    /// Spezialisieren lässt sich nicht zurücknehmen, nur durch Verkaufen (07).
    static let specializeFinal = "Endgültig, nur Verkaufen hebt es auf."
    static func specializeLine(_ specialization: Specialization, cost: Int) -> String {
        "\(name(specialization)) für \(cost) Gold"
    }
    static func confirmSpecialize(_ specialization: Specialization, cost: Int) -> String {
        "Nochmal tippen: \(name(specialization)) (\(cost))"
    }
    /// Beim ersten gepanzerten Gegner einer Mission (P2-10).
    static let armorHint = "Gepanzert: Steine schlagen durch"
    /// Erste Heilung einer Mission (D-175): was sie tut und was hilft, in einem Satz.
    static let healHint = "Heilt ihre Nachbarn: zuerst sie"
    /// Boss (P3-4). Der Satz zum Schild sagt, was jetzt zählt: die Gerufenen.
    static let bossName = "Moorkönig"

    /// Gegnernamen für die Wellenvorschau (A-2), mit Anzahl gebeugt.
    static func enemy(_ kind: EnemyKind, count: Int) -> String {
        switch kind {
        case .raider: "\(count) Plünderer"
        case .runner: "\(count) Flitzer"
        case .brute: count == 1 ? "1 Panzerbestie" : "\(count) Panzerbestien"
        case .moorKing: count == 1 ? "der \(bossName)" : "\(count) Moorkönige"
        case .witch: count == 1 ? "1 Moorhexe" : "\(count) Moorhexen"
        case .puffball: count == 1 ? "1 Pilzbalg" : "\(count) Pilzbälge"
        case .sporeling: count == 1 ? "1 Sporling" : "\(count) Sporlinge"
        case .shadowFlyer: count == 1 ? "1 Schattenflieger" : "\(count) Schattenflieger"
        case .shieldBearer: "\(count) Schildträger"
        }
    }

    /// Was VoiceOver am Zettel liest: „Welle 2: 8 Plünderer, 4 Flitzer, neu: Flitzer“.
    static func forecast(_ forecast: WaveForecast) -> String {
        let parts = forecast.entries.map { entry in
            let name = enemy(entry.kind, count: entry.count)
            let told = entry.entrance.map { "\(name) \(from($0))" } ?? name
            return entry.counter.map { "\(told) (\(counter($0)))" } ?? told
        }.joined(separator: ", ")
        let fresh = forecast.entries.filter(\.isNew).map { enemy($0.kind, count: $0.count) }
        let named = waveRole(forecast.role).map { "\(nextWaveShort(forecast.wave + 1)), \($0)" }
        let head = "\(named ?? nextWaveShort(forecast.wave + 1)): \(parts)"
        let told = fresh.isEmpty ? head : "\(head), neu: \(fresh.joined(separator: ", "))"
        return forecast.avalanche ? "\(told), \(avalancheWarning)" : told
    }
    /// Konter am Zettel für VoiceOver (T-3, D-451): „8 Plünderer (Blitzturm stark)“.
    static func counter(_ kind: TowerKind) -> String { "\(name(kind)) stark" }
    /// Reihe an der Turmtafel (T-3, D-452): „stark gegen Plünderer, wirkungslos gegen Panzerbestie“.
    static func matchups(strong: [EnemyKind], useless: [EnemyKind]) -> String {
        var parts: [String] = []
        if !strong.isEmpty { parts.append("stark gegen \(strong.map(enemyName).joined(separator: ", "))") }
        if !useless.isEmpty { parts.append("wirkungslos gegen \(useless.map(enemyName).joined(separator: ", "))") }
        return parts.joined(separator: ", ")
    }
    /// Gegnername ohne Anzahl für die Tafel.
    /// VoiceOver am Hauptziel (D-455): „62 % des Schadens gegen Plünderer, stark“.
    static func mainTarget(_ target: MainTarget) -> String {
        let base = "\(TowerStatTexts.percent(target.share)) des Schadens gegen \(enemyName(target.kind))"
        if target.factor > 1 { return base + ", stark" }
        if target.factor < 1 { return base + ", schwach" }
        return base
    }

    static func enemyName(_ kind: EnemyKind) -> String {
        switch kind {
        case .raider: "Plünderer"
        case .runner: "Flitzer"
        case .brute: "Panzerbestie"
        case .moorKing: bossName
        case .witch: "Moorhexe"
        case .puffball: "Pilzbalg"
        case .sporeling: "Sporling"
        case .shadowFlyer: "Schattenflieger"
        case .shieldBearer: "Schildträger"
        }
    }
    /// Lawine (R2-D, D-414): kurz genug für das Schild am Zettel.
    static let avalancheWarning = "Lawine!"
    /// Eingang am Zettel für VoiceOver (A-9, D-243): „16 Flitzer von Süden“.
    static func from(_ entrance: Entrance) -> String {
        switch entrance {
        case .west: "von Westen"
        case .east: "von Osten"
        case .north: "von Norden"
        case .south: "von Süden"
        }
    }
    /// Gelände (A-6, D-231): kurz genug für die Kachel der Reichweite.
    static let heightName = "Anhöhe"
    /// Klippe (D-386): Reichweite am Boden und weiter in die Luft.
    static let cliffName = "Klippe"
    /// Rolle der nächsten Welle für VoiceOver am Zettel (D-236); nur Spitze und Finale.
    static func waveRole(_ role: WaveRole?) -> String? {
        switch role {
        case .peak: "Spitze"
        case .finale: "Finale"
        default: nil
        }
    }
    static let bossArrives = "Der Moorkönig kommt!"
    static let bossShield = "Schild! Er ruft Verstärkung."
    static let bossShieldDown = "Schild fällt"
    static func bossHealth(percent: Int, shielded: Bool) -> String {
        shielded ? "\(percent) Prozent, Schild steht" : "\(percent) Prozent Leben"
    }
    /// Sporenfunke (E2, P2-8): Blitz trifft ein verlangsamtes Ziel.
    static let sparkWord = "Sporenfunke!"
    /// Einmal je Gerät unter dem ersten Funken (K8). Beschreibt die Regel, verspricht keinen Bonus.
    static let sparkSentence = "Gebremst rücken sie zusammen – der Blitz trifft mehr."
    /// VoiceOver, solange Hand bzw. Pfeil des Einstiegs stehen.
    static let guideBuild = "Tippe auf ein helles Feld neben dem Weg, um einen Turm zu bauen."
    static let guideWave = "Ruft die erste Welle jetzt."
    static let upgrade = "Aufwerten"
    static let upgradeArmed = "Stufe 2: gleiche Rolle, spürbar stärker."
    static let upgradeUnlocks = "Schaltet die Zielwahl frei."
    static let upgradeUnlocksNothing = "Größere Wirkung im selben Kreis."
    static func confirmUpgrade(_ cost: Int) -> String { "Nochmal tippen: aufwerten (\(cost))" }
    static func upgradeLine(_ cost: Int) -> String { "Aufwerten für \(cost) Gold" }
    static func targetMode(_ mode: TargetMode) -> String {
        switch mode {
        case .first: "Erster"
        case .last: "Letzter"
        case .strongest: "Stärkster"
        }
    }
    static func targetLine(_ mode: TargetMode) -> String { "Ziel: \(targetMode(mode))" }
    static func targetHint(_ mode: TargetMode) -> String {
        switch mode {
        case .first: "Ziel: wer am weitesten ist"
        case .last: "Ziel: wer zuletzt kam"
        case .strongest: "Ziel: der Zäheste"
        }
    }

    static func missing(_ gold: Int) -> String { "fehlt \(gold)" }
    static let tapAgainToBuild = "Nochmal tippen: bauen"
    static let notEnoughGold = "Zu wenig Gold"
    static let sellArmed = "Sicher?"
    static func confirmSell(refund: Int) -> String { "Nochmal tippen: +\(refund) Gold" }
    static func refundLine(_ refund: Int) -> String { "Verkauf bringt +\(refund) Gold" }

    static let giveUp = "Aufgeben"
    static let menu = "Menü"
    static let wonBanner = "Sieg!"
    static let lostBanner = "Die Festung ist gefallen"
    static let againWon = "Nochmal spielen"
    static let againLost = "Nochmal versuchen"
    static let livesLeft = "Leben übrig"
    static let duration = "Dauer"
    static let towersBuilt = "Türme gebaut"
    static let wavesHeld = "Wellen gehalten"
    static let enemiesDefeated = "Besiegte Gegner"
    static func clock(_ seconds: Int) -> String {
        let rest = seconds % 60
        return "\(seconds / 60):\(rest < 10 ? "0" : "")\(rest)"
    }
    static func nextWaveShort(_ wave: Int) -> String { "Welle \(wave)" }

    static let play = "Spielen"
    static let watch = "Vorführung ansehen"
    static let spike = "Leistungsprobe"
    static let frameMeterToggle = "Bildrate"
    static let frameMeterLabel = "Bildrate"

    /// „M6a · Welle 8 · 58 fps · Ruckler 2, längstes 120 ms · Szene 1,4 ms“ (L-1, D-303).
    static func frameMeter(mission: String, wave: Int, fps: Double, hitches: Int, worstMS: Double, sceneMS: Double) -> String {
        let short = mission.replacingOccurrences(of: "mvp-mission-0", with: "M")
            .replacingOccurrences(of: "mission-0", with: "M")
        let scene = sceneMS.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "de_DE")))
        return "\(short) · Welle \(wave) · \(Int(fps.rounded())) fps · Ruckler \(hitches), längstes \(Int(worstMS.rounded())) ms · Szene \(scene) ms"
    }
    static let mission = "Mission 1"
    static let offline = "Offline · ohne Konto"
}
