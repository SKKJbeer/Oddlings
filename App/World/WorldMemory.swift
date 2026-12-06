import Foundation

/// Welche Regionen der Spieler hat aufgehen sehen (W-1, D-356). Wie die Hinweise
/// des Einstiegs (`GuideMemory`) eine Voreinstellung, kein Teil des Spielstands:
/// Was offen ist, folgt allein aus dem Fortschritt; hier steht nur, ob der
/// Moment schon gezeigt wurde. Ein Verlust kostet höchstens eine Wiederholung.
struct WorldMemory {
    var defaults: UserDefaults = .standard

    static let key = "world.revealed"

    /// Von außen gelesen: nur Zeichenketten zählen, alles andere heißt „nichts gesehen“.
    var seen: [String] {
        (defaults.array(forKey: Self.key) ?? []).compactMap { $0 as? String }
    }

    func markSeen(_ region: String) {
        guard !seen.contains(region) else { return }
        defaults.set(seen + [region], forKey: Self.key)
    }

    /// Für Oberflächentests (`--e2e-frisch`): wie eine neue App.
    func reset() { defaults.removeObject(forKey: Self.key) }
}
