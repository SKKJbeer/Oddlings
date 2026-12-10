import SwiftUI

/// Aussehen und Takt der Weltkarte (W-1). Zeiten aus der Tabelle 3.3 des Konzepts
/// region-2-und-weltkarte.md; Farben aus `UITheme`, Wolken aus dem Weltbild.
enum WorldStyle {
    static let image = "map_world"
    /// Freigestellte Wolken aus dem Weltbild (art/karten/welt/weltkarte.py).
    static let clouds = ["map_cloud_a", "map_cloud_b", "map_cloud_c"]
    /// Seitenverhältnis des Weltbilds, wie in world.json.
    static let aspect: CGFloat = 1.6
    /// Meer um das Weltbild (D-470): dieselbe Leinwand auf 2,4:1 verbreitert, damit
    /// kein iPhone quer (bis 19,5:9) Balken zeigt (art/karten/welt/meer.py).
    static let seaImage = "map_world_sea"
    static let canvasAspect: CGFloat = 2.4

    /// Fahrt hinein bis zur Missionstafel, gesamt (Konzept: rund 1,6 s).
    static let inbound: Double = 1.6
    /// Höhepunkt der weißen Wolkenschicht; dort liegt der Schnitt.
    static let whitePeak: Double = 0.9
    /// Durchflug mit Schärfe (W-2, Karte S58, D-572 bis D-575):
    /// Schleier statt Weiß: höchstens so dicht liegt die Wolke über dem Schnitt, weil die
    /// gemalte Regionskarte schon vorher in der Welt liegt und der Schnitt nichts zu verbergen hat.
    static let hazePeak: Double = 0.35
    /// Ab hier blendet die Regionskarte in ihr Rechteck der Weltkarte ein; scharf ist sie
    /// `detailLead` vor dem Schnitt. So wird die Welt beim Heranfahren nie zum Matsch.
    static let detailStart: Double = 0.35
    static let detailLead: Double = 0.1
    /// Bogen: Die Kamera taucht unterwegs um diesen Anteil der Schirmhöhe ab und neigt
    /// sich um höchstens so viele Grad; am Ziel steht beides wieder auf null (Match-Cut).
    static let arcLift: CGFloat = 0.05
    static let tiltDegrees: Double = 2
    /// Nachfedern: Die Kamera fährt um diesen Faktor zu weit, die Regionskarte federt zurück.
    static let arrivalOvershoot: CGFloat = 1.035
    static let arrivalSettle: Double = 0.6
    static let arrivalBounce: Double = 0.28
    /// Tafel und Kopfleiste der Regionskarte gleiten nach dem Schnitt herein.
    static let panelArrival: Double = 0.35
    /// Fernste der drei Wolkenebenen: langsamer und blasser, für Tiefe.
    static let farCloudSpeed: CGFloat = 0.45
    static let farCloudOpacity: Double = 0.55

    /// Fahrt heraus (Konzept: 1,1 s).
    static let outbound: Double = 1.1
    /// „Bewegung reduzieren“: nur eine kurze Überblendung (Konzept 4.2).
    static let reducedMotion: Double = 0.35
    /// Das Aufreißen nach dem Bosssieg, bis der Titel wieder geht.
    static let reveal: Double = 4.6
    /// Auf der Regionskarte: Weiß klärt sich, Knoten fallen versetzt (Tabelle 3.3, 1,1 bis 1,3 s).
    static let arrivalFade: Double = 0.45
    static let nodeStagger: Double = 0.06

    /// Gesperrte Region: entsättigt und abgedunkelt unter der Wolkenbank.
    static let lockedShade: Double = 0.38
    /// Wolkenbank: Größe einer Wolke als Anteil der Regionsbreite, Abdrift in Punkten.
    static let bankCloud: CGFloat = 0.62
    static let drift: CGFloat = 6
    static let driftPeriod: Double = 9
    /// Vordergrundwolken bei der Fahrt, als Anteil der Schirmbreite.
    static let flightCloud: CGFloat = 0.75
    /// Dieselben Wolken mit fester Unschärfe (W-2, D-571, art/karten/welt/gesperrt.py):
    /// kein Weichzeichner je Bild mehr. Die weiche Fassung hat Rand für die Unschärfe
    /// und ist darum um diesen Faktor breiter als die scharfe.
    static let flightCloudsSoft = ["map_cloud_c_soft", "map_cloud_a_soft"]
    static let softCloudGrowth: CGFloat = 1.08

    /// Gesperrte Region als fertiges Bild (W-2, D-571): grau, abgedunkelt um
    /// `lockedShade`, weicher Rand. Das Bild deckt das Rechteck der Region plus
    /// `lockedMargin` der Regionsbreite je Seite (gesperrt.py rechnet mit demselben Wert).
    static func lockedImage(_ region: String) -> String { "map_world_locked_\(region)" }
    static let lockedMargin: CGFloat = 0.12

    /// Bildrate der Fahrt am Gerät (W-2, D-570, Schalter „Bildrate“): so lange steht die
    /// Tafel nach der Fahrt, mit diesem Abstand zum Rand der sicheren Fläche.
    static let flightMeterShown: Double = 5
    static let flightMeterInset: CGFloat = 12
    /// Die Messung läuft so lange über das Ende der Fahrt hinaus: Das erste Bild am
    /// Ziel (Aufbau der Karte, Knoten) gehört zur Fahrt.
    static let flightMeasureTail: Double = 0.3

    static let sea = Color(red: 0.06, green: 0.20, blue: 0.27)
    static let gold = UITheme.coin
    static let road = Color(red: 0.98, green: 0.80, blue: 0.36)
    static let roadWidth: CGFloat = 5
    static let rim: CGFloat = 3
    static let plateHeight: CGFloat = 30
    static let selectedLift: CGFloat = 1.03
    static let infoWidth: CGFloat = 300
    static let margin: CGFloat = 12
}
