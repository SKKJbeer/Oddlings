import Foundation
import OddlingsCore

/// Wie weit eine Figur je Schritt kommt (D-551), aus `gangarten.json`.
///
/// `schritt` misst die Grafikkette (tools/figuren-3d/folge.py): So weit wandert
/// der stehende Fuß im Bild zurück, während der Körper vorankommt. Schaltet die
/// App das Laufbild nach genau dieser Strecke weiter, steht der Fuß still auf dem
/// Boden. `weg` ist die Strecke, nach der die App tatsächlich weiterschaltet: Die
/// Beine der Figuren sind kurz, und mit `schritt` allein trippelte der Flitzer
/// dreißigmal in der Sekunde. `weg` ist darum so gewählt, dass der Takt zur Figur
/// passt (Panzerbestie stampft, Sporling trippelt); der Rest, `1 − schritt/weg`,
/// ist das Gleiten, das bleibt. Bis 0.90 lag es für alle bei 0,24 Feldern und
/// damit beim Plünderer bei 68 %, was wie Schweben aussah.
/// Darstellung, kein Spielwert: Die Zahlen liegen bei der App (Regel 7 gilt der
/// Simulation).
struct Gangart: Equatable {
    /// Gemessene Schrittlänge der Bildfolge in Feldern; nil ohne Messung (Gemälde).
    var schritt: Double?
    /// Strecke je Schritt, nach der die App das Laufbild weiterschaltet.
    var weg: Double

    /// Anteil der Strecke, auf dem der stehende Fuß über den Boden gleitet.
    var gleiten: Double? { schritt.map { max(0, 1 - $0 / weg) } }
}

@MainActor
enum Gangarten {
    static let table: [EnemyKind: Gangart] = {
        guard let url = Bundle.main.url(forResource: "gangarten", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [:] }
        return parse(data)
    }()

    /// Strecke je Schritt für die Bildfolge; ohne Eintrag der alte feste Wert.
    static func weg(_ kind: EnemyKind) -> Double { table[kind]?.weg ?? FxStyle.frameStride }

    /// Nur bekannte Arten mit positivem `weg`; Einträge, die nicht passen, fallen
    /// weg, statt die ganze Tabelle zu verwerfen (wie `BattlefieldLight`).
    static func parse(_ data: Data) -> [EnemyKind: Gangart] {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        var result: [EnemyKind: Gangart] = [:]
        for (key, value) in object {
            guard let kind = EnemyKind(rawValue: key), let entry = value as? [String: Any],
                  let weg = entry["weg"] as? Double, weg > 0 else { continue }
            let schritt = (entry["schritt"] as? Double).flatMap { $0 > 0 ? $0 : nil }
            result[kind] = Gangart(schritt: schritt, weg: weg)
        }
        return result
    }
}
