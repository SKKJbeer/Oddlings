import Foundation

/// Die Mission, wie sie gekämpft wird (T-5, D-456): Stufe, Volksbonus und die
/// Fähigkeit des gewählten Helden mit seiner Meisterschaft. App und Labor rufen
/// dieselbe Funktion, damit das Labor nie ein anderes Spiel misst als das, das
/// gespielt wird. Vorher rechnete das Labor mit Talenten und Ausrüstung, die
/// seit der Heldenliste im Kampf nicht mehr wirken.
public enum BattleSetup {
    public static func config(mission base: BalanceConfig, stage: MissionStage = .normal, race: RaceConfig?,
                              hero: HeroDefinition?, progress: [HeroProgress]) -> BalanceConfig? {
        guard var mission = base.stage(stage) else { return nil }
        // Der volksweite passive Bonus bleibt (z. B. Zwergen-Wachturm).
        if let race { mission = mission.applying(race) }
        guard let hero else { return mission }
        // Die aktive Fähigkeit kommt vom festen Helden und seiner Meisterschaft.
        return mission.applying(hero: hero, progress: progress)
    }
}

extension HeroDefinition {
    /// Alle Fertigkeiten auf der höchsten Stufe: der Held eines Spielers, der
    /// lange genug gespielt hat (Punkte gibt es für jeden Sieg, auch wiederholt).
    public var mastered: HeroProgress {
        HeroProgress(heroID: id, levels: Dictionary(uniqueKeysWithValues: skills.map { ($0.id, $0.maxLevel) }))
    }
}

extension HeroTable {
    /// Freigeschaltete Helden eines Volks in der Reihenfolge der Datei.
    public func unlocked(race: Race, stars: Int) -> [HeroDefinition] {
        unlocked(stars: stars).filter { $0.race == race }
    }
}
