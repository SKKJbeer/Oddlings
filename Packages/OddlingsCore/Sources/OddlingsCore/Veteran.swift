import Foundation

/// Veteran-Stufe einer Mission (A-10, D-148, D-260): dieselbe Karte mit mehr
/// Druck, offen nach dem ersten Sieg. Die Faktoren stehen in der Missionsdatei
/// und sind im Labor abgestimmt.
public struct VeteranConfig: Codable, Equatable, Sendable {
    /// Lebensfaktor jeder Welle mal diesen Wert, mindestens 1.
    public var hpScale: Double
    /// Anzahl jeder Gruppe mal diesen Wert, kaufmännisch gerundet, mindestens 1.
    /// Ein Boss bleibt einer (höchstens ein Boss je Welle).
    public var countScale: Double
    /// Startgold mal diesen Wert, in (0, 1]: Veteranen bauen knapper.
    public var startGold: Double

    public init(hpScale: Double, countScale: Double, startGold: Double) {
        self.hpScale = hpScale
        self.countScale = countScale
        self.startGold = startGold
    }
}

/// Auf welcher Stufe eine Mission gespielt wird. Die Simulation kennt das nicht;
/// Fortschritt, Fortsetzen und Oberfläche tragen es mit.
public enum MissionStage: String, Codable, CaseIterable, Sendable {
    case normal
    case veteran
}

extension BalanceConfig {
    /// Die Konfiguration der Veteran-Stufe, nil, wenn die Mission keine hat.
    /// Das Ergebnis ist eine gewöhnliche Mission ohne eigenen Veteran-Block, damit
    /// Simulation, Prüfsumme und Fortsetzen nichts von Stufen wissen müssen.
    public func veteranStage() -> BalanceConfig? {
        guard let veteran else { return nil }
        var config = self
        config.veteran = nil
        config.mission.startGold = Int((Double(mission.startGold) * veteran.startGold).rounded())
        config.waves = waves.map { wave in
            var wave = wave
            wave.hpScale *= veteran.hpScale
            wave.groups = wave.groups.map { group in
                guard enemies[group.enemy]?.boss == nil else { return group }
                var group = group
                group.count = Int((Double(group.count) * veteran.countScale).rounded())
                return group
            }
            return wave
        }
        return config
    }

    /// Die Konfiguration einer Stufe; Veteran ohne Veteran-Block gibt nil.
    public func stage(_ stage: MissionStage) -> BalanceConfig? {
        switch stage {
        case .normal: self
        case .veteran: veteranStage()
        }
    }

    func veteranIssues() -> [ConfigIssue] {
        guard let veteran else { return [] }
        var found: [ConfigIssue] = []
        if !(veteran.hpScale >= 1) { found.append(.init(field: "veteran.hpScale", rule: .mustBeAtLeastOne)) }
        if !(veteran.countScale >= 1) { found.append(.init(field: "veteran.countScale", rule: .mustBeAtLeastOne)) }
        if !(veteran.startGold > 0 && veteran.startGold <= 1) {
            found.append(.init(field: "veteran.startGold", rule: .mustBeFraction))
        }
        return found
    }
}
