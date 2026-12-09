import OddlingsCore
import SpriteKit

/// Alle Darstellungswerte der Platzhaltergrafik an einer Stelle. Spielwerte
/// stehen nie hier, sondern in der Missionsdatei (Architekturregel 7); diese
/// Zahlen bestimmen nur Aussehen und Dauer von Effekten und fallen weg, sobald
/// die Assets aus dem Art-Direction-Thread da sind (docs/art/asset-vertrag.md).
@MainActor
enum BattleStyle {
    static let background = SKColor(red: 0.20, green: 0.34, blue: 0.22, alpha: 1)
    static let path = SKColor(red: 0.62, green: 0.50, blue: 0.33, alpha: 1)
    static let pathWidth: CGFloat = 0.8
    /// Bauplätze erscheinen nur beim Bauen (D-121); dann deutlicher als das
    /// frühere Dauerraster, das die gemalte Wiese kariert hat.
    static let buildZone = SKColor(white: 1, alpha: 0.16)
    static let buildZoneCorner: CGFloat = 0.16
    static let buildZoneFade: TimeInterval = 0.18
    static let buildZoneInset: CGFloat = 0.06
    /// Bauplätze um den Finger (A-2, D-157), in Feldern: voll bis hier, dann
    /// weich auf null bei `buildZoneReach`. Drei Felder sind so weit, wie ein
    /// Turm in Region 1 höchstens reicht; weiter weg braucht man den Platz nicht
    /// zum Vergleichen.
    static let buildZoneFullRadius = 1.5
    static let buildZoneReach = 3.0
    /// Vor der ersten Welle ohne Auswahl: alle Plätze, aber gedämpft, damit die
    /// Karte lesbar bleibt und man trotzdem sieht, wo gebaut werden kann.
    static let buildZoneIdleAlpha = 0.45
    /// So viele Zellen reicht der gemalte Boden links und rechts (`width`) und
    /// oben und unten (`height`) über das Feld hinaus. Unter der Kopfleiste ist
    /// die Karte auf dem iPhone bis zu 22,7 Zellen breit, auf dem iPad bis zu
    /// 11,3 hoch. Steht auch im Asset-Vertrag (`rand`).
    static let groundMargin = CGSize(width: 4, height: 2)

    static func towerColor(_ kind: TowerKind) -> SKColor {
        switch kind {
        case .watch: SKColor(red: 0.85, green: 0.78, blue: 0.62, alpha: 1)
        case .lightning: SKColor(red: 0.45, green: 0.65, blue: 1.00, alpha: 1)
        case .spore: SKColor(red: 0.62, green: 0.85, blue: 0.35, alpha: 1)
        case .bank: SKColor(red: 0.95, green: 0.78, blue: 0.30, alpha: 1)
        }
    }

    /// Zwergenbank (P2-5): Balken unter dem Turm, in Feldern unter dem Fuß.
    static let bankBarDrop: CGFloat = 0.32
    static let bankFill = SKColor(red: 1.00, green: 0.84, blue: 0.25, alpha: 1)
    static let bankSpent = SKColor(white: 0.55, alpha: 1)
    /// Schild gepanzerter Gegner (P2-10): kühles Eisen, dunkler Rand, Höhe in Feldern.
    static let armorBadgeFill = SKColor(red: 0.72, green: 0.76, blue: 0.82, alpha: 1)
    static let armorBadgeStroke = SKColor(red: 0.20, green: 0.22, blue: 0.27, alpha: 1)
    static let armorBadgeSize: CGFloat = 0.26
    static let bankEmptyAlpha: CGFloat = 0.6

    static func enemyColor(_ kind: EnemyKind) -> SKColor {
        switch kind {
        case .raider: SKColor(red: 0.85, green: 0.30, blue: 0.25, alpha: 1)
        case .runner: SKColor(red: 0.95, green: 0.65, blue: 0.20, alpha: 1)
        case .brute: SKColor(red: 0.55, green: 0.25, blue: 0.55, alpha: 1)
        case .moorKing: SKColor(red: 0.25, green: 0.40, blue: 0.25, alpha: 1)
        case .witch: SKColor(red: 0.40, green: 0.30, blue: 0.60, alpha: 1)
        case .puffball: SKColor(red: 0.75, green: 0.60, blue: 0.40, alpha: 1)
        case .sporeling: SKColor(red: 0.95, green: 0.82, blue: 0.40, alpha: 1)
        case .shadowFlyer: SKColor(red: 0.24, green: 0.22, blue: 0.42, alpha: 1)
        case .shieldBearer: SKColor(red: 0.55, green: 0.75, blue: 0.90, alpha: 1)
        }
    }

    /// Größen in Feldern, wie im Asset-Vertrag.
    static let towerFootprint: CGFloat = 0.8
    static let towerHeight: CGFloat = 1.1
    /// Gemalte Bilder sind Quadrate mit dem Fuß auf Höhe des Ankers
    /// (art/asset-vertrag.json; die CI prüft die Bilder dagegen).
    static let towerSpriteSide: CGFloat = 1.9
    static let fortressSpriteSide: CGFloat = 4.0
    /// Schütze auf dem Wachturm (A-5 Teil 3, D-185): Quadrat wie die Gegnerbilder,
    /// Figur rund 0,5 Felder hoch (art/asset-vertrag.json, `tower_guard_*`).
    static let guardSpriteSide: CGFloat = 0.62
    static let guardAnchorY: CGFloat = 0.1
    /// Mündung der Armbrust: Anteil der Bildbreite vor der Figur und der Bildhöhe über dem Fuß.
    static let guardMuzzleReach: CGFloat = 0.28
    static let guardMuzzleHeight: CGFloat = 0.42
    /// Boden vor dem Fuß über dem Turm (D-202): über Bild und Schützen, unter der Bankleiste.
    static let grassZ: CGFloat = 1.5
    /// Schatten (D-120, D-196), Quadrat mit dem Anker des Turmbildes in der Mitte;
    /// dieselbe Seite wie in art/asset-vertrag.json.
    static let towerShadowSide: CGFloat = 2.4
    /// Die Torburg (Grafik 11, D-191) steht im Rand hinter dem Wegende, nicht im
    /// Feld; wo genau, rechnet `FortressPlacement`.
    static let fortressAnchorY: CGFloat = 0.34
    /// Pfeil am Eingang der wartenden Welle (A-9, D-243): Länge in Feldern, wie
    /// weit hinter dem Kartenrand er auf dem Weg steht, und wie er atmet.
    static let entranceArrowLength: CGFloat = 1.1
    /// Schild „Lawine!“ über dem Zettel (D-414): so weit über seiner Oberkante, als Anteil der Höhe.
    static let avalancheTagLift: CGFloat = 0.42
    /// Schneebrett der Lawine (D-415): Kantenlänge als Vielfaches eines Felds; etwas größer als
    /// das Rechteck, damit es den Weg sichtbar zuschüttet.
    static let avalancheSide: CGFloat = 1.9
    static let entranceArrowInset = 0.9
    static let entranceArrowPeriod = 1.4
    static let entranceArrowDim: CGFloat = 0.55
    static let entranceArrowFill = SKColor(red: 1.0, green: 0.84, blue: 0.38, alpha: 1)
    static let entranceArrowLine = SKColor(red: 0x22 / 255, green: 0x16 / 255, blue: 0x0F / 255, alpha: 1)
    /// Reihenfolge innerhalb der Bodenebene. `ignoresSiblingOrder` zeichnet
    /// Geschwister mit gleicher zPosition beliebig; bis 0.10.3 lag so die
    /// Festung unter dem Boden.
    static let groundZ: CGFloat = -1
    static let fortressZ: CGFloat = 1
    /// Flughöhe eines Fliegers über seinem Schatten, in Feldern (D-366): hoch genug,
    /// dass er über einem Wachturm liest, niedrig genug, dass Schatten und Figur
    /// als eins erkannt werden.
    static let flyAltitude: CGFloat = 0.9
    /// Strecke in Feldern, über die eine Figur am Mundloch eines Stollens ein- und ausblendet (D-424).
    static let tunnelFade: Double = 0.5
    static func enemyHeight(_ kind: EnemyKind) -> CGFloat {
        switch kind {
        case .raider: 0.9
        case .runner: 0.99
        case .brute: 1.44
        // Der Boss soll sich wie ein Auftritt anfühlen (P3-4): deutlich größer als die Panzerbestie.
        case .moorKing: 2.3
        // Seit 0.43.0 gleich der Seite im Asset-Vertrag, wie bei den anderen
        // 3D-Figuren: Der Pilzbalg ist breit, nicht hoch, und wirkt mit 0,8 schon schwer.
        case .witch: 0.94
        case .puffball: 1.03
        // Klein, damit man drei aus einem Balg sofort als „wenig, aber viele“ liest.
        case .sporeling: 0.6
        // Spannweite statt Höhe: Der Schattenflieger liest sich über die Flügel (D-366).
        case .shadowFlyer: 1.0
        // Gedrungen, aber mit dem Schild breiter als ein Plünderer (D-390).
        case .shieldBearer: 0.9
        }
    }

    static let healthBack = SKColor(white: 0, alpha: 0.6)
    static let healthFill = SKColor(red: 0.35, green: 0.90, blue: 0.40, alpha: 1)
    static let healthWidth: CGFloat = 0.7
    static let healthHeight: CGFloat = 0.08

    static let leak = SKColor(red: 1.00, green: 0.25, blue: 0.20, alpha: 1)
    static let fortress = SKColor(red: 0.55, green: 0.55, blue: 0.62, alpha: 1)

    /// Mondmal am Gegner (R-4); die Effekte der Fähigkeiten stehen in `FxStyle`.
    static let markTint = SKColor(red: 0.70, green: 0.75, blue: 1.00, alpha: 1)
    /// Mauer in Feldern: quer zum Weg so breit wie der Weg, dazu die Dicke.
    static let wallLength: CGFloat = 1.1
    static let wallThickness: CGFloat = 0.28
    /// So weit vor und hinter der Mauer wird die Wegrichtung abgelesen.
    static let wallProbe: Double = 0.05
    static func abilitySymbol(_ kind: AbilityKind) -> String {
        switch kind {
        case .stoneRain: "circle.hexagongrid.circle.fill"
        case .bulwark: "shield.lefthalf.filled"
        case .moonMark: "moon.stars.fill"
        }
    }
    /// Lilita One (D-032), angemeldet in `AppFonts`.
    static let font = AppFonts.display
    static let fastSpeed = 2

    static let selection = SKColor(red: 1.00, green: 0.95, blue: 0.70, alpha: 1)
    /// Vorschau vor dem Kauf (A-2, P1): der Turm halb durchsichtig an seinem Platz.
    static let previewAlpha: CGFloat = 0.55
    /// Reichweite als Weg im Kreis (D-156): Der Kreis bleibt nur als feine
    /// Linie, der abgedeckte Weg leuchtet. Breite in Feldern, etwas schmaler als
    /// der gemalte Weg, damit dessen Rand sichtbar bleibt.
    static let rangeRingAlpha: CGFloat = 0.45
    static let coverageWidth: CGFloat = 0.55
    static let coverageColor = SKColor(red: 1.00, green: 0.93, blue: 0.55, alpha: 0.55)
    /// Gemalte Ringe (A-5, `GroundMarks`): Randbreite in Feldern, Schein innen 0 bis 1.
    static let rangeRim: CGFloat = 0.16
    static let rangeWash: Double = 0.16
    static let cellMarkRadius: CGFloat = 0.5
    static let cellMarkRim: CGFloat = 0.14
    static let cellMarkWash: Double = 0.30

    /// Bedienung: Apples Mindestgröße für Tippziele ist 44 pt.
    static let tapTarget: CGFloat = 48
    static let menuSpacing: CGFloat = 6
    static let menuPadding: CGFloat = 6
    static let screenMargin: CGFloat = 8
    /// Knapp unter der Tippgröße: Im Querformat zählt jeder Punkt Höhe für die Karte.
    static let hudHeight: CGFloat = 40
    static let hudMargin: CGFloat = 6
    /// Rand über dem Raster, in dem die Schilder der Kopfleiste schweben (D-180).
    /// Darunter liegt der gemalte Überstand des Kampfplatzes, kein Spielfeld.
    static var boardTop: CGFloat { hudHeight + 2 * hudMargin }
    /// Schilder der Kopfleiste (D-180): Höhe der Wertschilder, Seite des
    /// aufgelegten Symbols, Abstand zwischen Schildern, weicher Schatten.
    static let plaqueHeight: CGFloat = 34
    static let plaqueIcon: CGFloat = 38
    static let plaqueSpacing: CGFloat = 6
    static let plaqueRadius: CGFloat = 12
    static let plaqueShadowRadius: CGFloat = 5
    static let plaqueShadowOpacity: Double = 0.35
    /// Bossleiste über der Karte (P3-4).
    static let bossBarWidth: CGFloat = 260
    static let bossBarHeight: CGFloat = 14
    /// Kreismenü (07-ui-ux.md, Grundsatz 5): runde Knöpfe deutlich über 44 pt.
    static let ringButton: CGFloat = 54
    static let ringGap: CGFloat = 6
    /// Breit genug, dass jede Zeile der Bank in voller Größe passt (A-2, P5,
    /// `TextFitTests`); bei 214 lief „Ab 20 s alle 4 s +5, bis 300 Gold“ über.
    static let infoPanel = CGSize(width: 240, height: 96)
    /// Tafel mit Turmwerten (D-130): Titel, vier Kacheln, eine Zeile, was das
    /// nächste Tippen tut. Breiter, damit „15,0 → 22,5 +50 %“ in eine Kachel passt.
    static let statPanel = CGSize(width: 256, height: 176)
    /// Flache Leiste, wenn die hohe Tafel nirgends frei liegt (iPhone SE, vier Knöpfe).
    static let statStrip = CGSize(width: 380, height: 100)
    /// Innenabstände der Tafeln; `TextFitTests` misst jede Zeile gegen die
    /// Breite, die nach ihnen bleibt.
    static let statPanelPadding: CGFloat = 10
    static let statStripPadding: CGFloat = 8
    static let infoPanelPadding: CGFloat = 12
    /// Was die Tafel lieber nicht verdeckt (A-2, D-158): je Wegzelle unter ihr
    /// ein Punkt, die Festung so viel, dass sie jede Wegzelle aufwiegt.
    static let panelPathPenalty: CGFloat = 1
    static let panelFortressPenalty: CGFloat = 100
    /// Wegzelle ist, wessen Mitte so nah am Weg liegt; der gemalte Weg ist
    /// 0,8 Felder breit, eine Zelle daneben zählt halb sichtbar mit.
    static let panelPathReach = 0.75
    /// Zettel mit der Wellenvorschau unter „Welle n“ (A-2, D-159).
    static let forecastHeight: CGFloat = 30
    static let forecastIcon: CGFloat = 24
    /// Turmzeichen „stark“ am Gegnerbild des Zettels (T-3, D-451), so groß wie das „!“ plus Ring.
    static let counterBadge: CGFloat = 14
    /// Gegnerbilder in der Titelzeile der Turmtafel (T-3, D-452); höchstens so viele je Seite,
    /// damit der Titel lesbar bleibt.
    static let matchupIcon: CGFloat = 18
    static let matchupIcons = 3
    /// Bild des Hauptziels hinter der Kampfbilanz (D-455), etwas kleiner als die Konterreihe.
    static let mainTargetIcon: CGFloat = 15
    /// Breite je Gegnerart: Bild, Abstand und eine zweistellige Anzahl.
    static let forecastEntry: CGFloat = 52
    static let forecastSpacing: CGFloat = 6
    static let forecastPadding: CGFloat = 10
    static func forecastWidth(entries: Int) -> CGFloat {
        let n = CGFloat(max(1, entries))
        return 2 * forecastPadding + n * forecastEntry + (n - 1) * forecastSpacing
    }
    /// Tempo-Knopf in der Kopfleiste; der Zettel endet links davon.
    static let speedButtonWidth: CGFloat = 52
    /// Abstand des Zettels vom rechten Rand der sicheren Fläche: Rand der
    /// Kopfleiste, Pause, Tempo und die Abstände dazwischen.
    static var forecastTrailing: CGFloat { hudMargin + tapTarget + menuSpacing + speedButtonWidth + menuSpacing }
    static var hudMetrics: HudLayout.Metrics {
        HudLayout.Metrics(button: ringButton, gap: ringGap, margin: screenMargin, panel: infoPanel)
    }

    /// Einstieg (P2-8): so lange zögert der Spieler, bevor die Hand bzw. der
    /// Pfeil kommt. Schätzung bis zum Spieltest (S3), Bedienung, kein Spielwert.
    static let guideBuildDelay: Double = 6
    static let guideWaveDelay: Double = 5

    /// Längste Bildzeit, die nachgeholt wird.
    static let maxCatchUp: TimeInterval = 0.25

    // MARK: Leistung (L-1)

    /// Die Bildrate in der Anzeige gilt für diesen Abschnitt (Sekunden).
    static let frameMeterInterval: Double = 0.5
    /// Aufbau der Szene und erste Bilder zählen nicht als Ruckler (Sekunden).
    static let frameMeterWarmup: Double = 1
}
