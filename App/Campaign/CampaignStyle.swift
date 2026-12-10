import OddlingsCore
import SwiftUI

/// Farben und Schriften kommen aus `UITheme`; hier steht nur, was die Karte
/// allein braucht. Aussehen der gezeichneten Karte, bis `map_region01` aus dem Grafik-Thread da
/// ist; dann bleiben nur Knoten, Tafel und Seitenverhältnis.
enum CampaignStyle {
    /// Seitenverhältnis des Kartenbilds (16:10). Die Knotenlagen in
    /// region-01.json beziehen sich darauf. Die Karte deckt den Schirm und lässt sich
    /// ziehen (D-472); sie gleitet zum gewählten Knoten, damit keiner fehlt.
    static let mapAspect: CGFloat = 1.6
    /// Gemaltes Bild je Region: `region-02` → `map_region02` (D-373).
    static func mapImage(for campaignID: String) -> String {
        "map_" + campaignID.replacingOccurrences(of: "-", with: "")
    }
    static let panelWidth: CGFloat = 280
    static let margin: CGFloat = 12
    /// Ab so viel Weg ist ein Fingerzug ein Ziehen der Karte, kein Tippen.
    static let dragThreshold: CGFloat = 8
    /// Abstand, mit dem ein gewählter Knoten vom Rand der freien Fläche bleibt (D-472):
    /// halber Bossknoten und seine Sterne.
    static let revealMargin: CGFloat = 56
    /// Gespiegelter Streifen links der Karte (D-472): Abdunkeln zum Schirmrand hin,
    /// verteilt auf diesen Anteil der Bildbreite.
    static let mirrorShade: Double = 0.45
    static let mirrorFade: CGFloat = 0.08
    /// Die Tafel liegt als Blatt über der Karte.
    static let panelShadow: CGFloat = 12
    /// Tafel rechts (U3): so knapp, dass sie auf dem iPhone SE quer ganz passt.
    static let panelPadding: CGFloat = 14
    static let panelSpacing: CGFloat = 7
    static let startHeight: CGFloat = 54
    /// Wahl Normal oder Veteran über „Starten“ (A-10): kleiner, sie ist keine Haupthandlung.
    static let stageHeight: CGFloat = 34

    static let forestDeep = Color(red: 0.07, green: 0.14, blue: 0.10)
    static let forest = Color(red: 0.16, green: 0.30, blue: 0.19)
    static let forestLight = Color(red: 0.30, green: 0.47, blue: 0.27)
    static let swamp = Color(red: 0.24, green: 0.33, blue: 0.27)
    static let ruins = Color(red: 0.42, green: 0.40, blue: 0.34)
    static let trail = Color(red: 0.86, green: 0.76, blue: 0.56)
    static let gold = UITheme.coin
    static let goldDark = UITheme.goldShade
    static let wood = UITheme.woodFace
    static let woodDark = UITheme.wood
    static let parchment = UITheme.parchment
    static let locked = Color(white: 0.42)
    static let ink = UITheme.outline

    static let mainNode: CGFloat = 52
    static let bossNode: CGFloat = 66
    static let sideNode: CGFloat = 44
    static let starSize: CGFloat = 13
    static let trailWidth: CGFloat = 5
    static let ring: CGFloat = 4
    /// Ruhige, gut zentrierbare Kennung im Knoten, als Anteil des Knotens.
    static let nodeLabelScale: CGFloat = 0.36
    static let pulse: Double = 1.4
    static func raceSymbol(_ race: Race) -> String {
        switch race {
        case .dwarves: "hammer.fill"
        case .elves: "leaf.fill"
        }
    }
}
