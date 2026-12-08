import OddlingsCore
import UIKit

/// Haptik-Arten aus 07-ui-ux.md, Abschnitt 5.
enum Haptic: Equatable, Sendable {
    case selection, light, medium, heavy, warning, success, error
}

/// Handlungen, die schon vor der Simulation eine Rückmeldung brauchen: Sie
/// bauen oder kosten noch nichts, der Finger soll trotzdem spüren, dass der
/// Tipp ankam.
enum UserAction: Equatable, Sendable {
    case selectCell, preview, armSell, callWave, cannotAfford
}

/// Was der Spieler spürt. Die Zuordnung ist rein und getestet
/// (`FeedbackPlayerTests`); nur `play` fasst UIKit an. Ton kommt mit K9 hinzu.
@MainActor
enum FeedbackPlayer {
    static func haptic(for action: UserAction) -> Haptic {
        switch action {
        case .selectCell, .preview, .armSell: .selection
        case .callWave: .heavy
        case .cannotAfford: .warning
        }
    }

    /// Ereignisse aus der Simulation. Treffer, Tode und Wellenstarts bleiben
    /// still: In einer vollen Welle wären das Dutzende je Sekunde, und dann
    /// spürt man die eigene Handlung nicht mehr.
    static func haptic(for event: Event) -> Haptic? {
        switch event {
        case .towerBuilt: .medium
        case .towerSold: .light
        case .towerUpgraded: .medium
        // Kostet nichts und kommt aus einem Tipp, der schon `preview` gespürt hat.
        case .targetModeChanged: nil
        case .commandRejected: .warning
        case .enemyLeaked: .warning
        case .missionEnded(let won): won ? .success : .error
        case .abilityCast: .light
        case .abilityImpact: .heavy
        case .barrierRaised: .heavy
        case .barrierFell: nil
        // Der Schild des Bosses ist ein Wendepunkt (P3-4); Ruf und Fall nicht.
        case .bossShieldRaised: .heavy
        case .bossSummoned, .bossShieldDropped, .shieldAbsorbed, .shieldDeflected: nil
        // Die Lawine verschüttet einen Weg: ein Wendepunkt wie der Schild des Bosses (D-415).
        case .avalancheFell: .heavy
        // Heilen und Zerfallen betreffen Gegner, nicht den Spieler (D-175, D-176).
        case .enemiesHealed, .enemySplit: nil
        // Konter betreffen Gegner, nicht den Spieler (Konzept T).
        case .matchup: nil
        // Banken zahlen alle paar Sekunden; das soll nicht in der Hand summen.
        case .bankPaid, .bankEmptied, .earlyCallBonus: nil
        case .towerFired, .enemyDamaged, .armorAbsorbed, .enemySlowed, .enemyKilled, .waveStarted, .enemySpawned: nil
        }
    }

    static func play(_ haptic: Haptic) {
        guard AppSettings.vibration() else { return }
        switch haptic {
        case .selection: UISelectionFeedbackGenerator().selectionChanged()
        case .light: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .medium: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .heavy: UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case .warning: UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .success: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .error: UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }
}
