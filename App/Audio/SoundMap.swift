import OddlingsCore

/// Welcher Klang zu welchem Moment gehört, und welche Musik zu welcher Lage.
/// Rein und getestet (`SoundMapTests`): Die Tabelle aus dem Konzept steht hier
/// genau einmal.
enum SoundMap {
    /// Ein Klang mit Tonhöhenverschiebung in Halbtönen (vor der Streuung).
    struct Request: Equatable, Sendable {
        var cue: SoundCue
        var semitones: Float = 0
    }

    static func requests(for moment: SoundMoment) -> [Request] {
        switch moment {
        case .built: [Request(cue: .build)]
        // Kein neuer Klang: der Bauklang höher, dazu die Münze für das Gold (P2-6).
        case .upgraded: [Request(cue: .build, semitones: AudioStyle.upgradeSemitones), Request(cue: .coin)]
        case .sold: [Request(cue: .sell)]
        case .rejected: [Request(cue: .uiDeny)]
        case .fired(.watch, _, _): [Request(cue: .watchShot)]
        case .fired(.lightning, let links, let combo):
            [Request(cue: .boltShot, semitones: boltPitch(links: links))] + (combo ? [Request(cue: .combo)] : [])
        case .fired(.spore, _, _): [Request(cue: .sporePuff)]
        // Die Bank schießt nicht; sie meldet sich nur beim Auszahlen.
        case .fired(.bank, _, _): []
        case .damaged: [Request(cue: .hit)]
        // Kein neuer Klang: der Treffer tiefer, dumpf wie Metall statt Fleisch (P2-10).
        case .armored: [Request(cue: .hit, semitones: AudioStyle.armorSemitones)]
        case .slowed: [Request(cue: .slowed)]
        case .killed: [Request(cue: .enemyPop), Request(cue: .coin)]
        case .leaked: [Request(cue: .leak)]
        case .waveStarted: [Request(cue: .wave)]
        // Das Ende spricht die Musik (Fanfare oder Ausklang), kein eigener Klang.
        case .missionEnded: []
        case .abilityCast: [Request(cue: .abilityCast)]
        case .abilityImpact(let moon): [Request(cue: moon ? .moonImpact : .stoneImpact)]
        case .wallRaised: [Request(cue: .wallUp)]
        case .wallFell: [Request(cue: .wallDown)]
        // Leise Münze statt eigenem Klang: Gold kommt herein, wie beim Sturz.
        case .bankPaid, .earlyCallBonus: [Request(cue: .coin)]
        // Boss (P3-4): keine neuen Klänge, bis der Ton-Thread sie liefert. Alles
        // tiefer, damit es nach dem König klingt und nicht nach dem Spieler.
        case .bossArrived: [Request(cue: .wave, semitones: AudioStyle.bossSemitones)]
        case .bossShield: [Request(cue: .wallUp, semitones: AudioStyle.bossSemitones)]
        case .bossSummon: [Request(cue: .abilityCast, semitones: AudioStyle.bossSemitones)]
        case .bossShieldDown: [Request(cue: .wallDown, semitones: AudioStyle.bossSemitones)]
        // Heiler und Teiler (D-175, D-176): keine neuen Klänge (D-082), sondern
        // höher bzw. tiefer gestimmte vorhandene. Heilen hell und glockig wie der
        // Sporenfunke, Platzen dumpf wie ein Sporenpuls.
        case .healed: [Request(cue: .combo, semitones: AudioStyle.healSemitones)]
        case .split: [Request(cue: .sporePuff, semitones: AudioStyle.splitSemitones)]
        // Weltkarte (W-1, D-358): keine neuen Dateien (D-082). Der Flug ist ein
        // tiefer Wellenruf hinter dem Bestätigen, das Aufreißen ein tiefer
        // Mauersturz unter dem Wellenruf, wie eine Fanfare aus Stein.
        case .regionEntered: [Request(cue: .uiConfirm), Request(cue: .wave, semitones: AudioStyle.flightSemitones)]
        case .regionLocked: [Request(cue: .uiDeny)]
        case .regionRevealed: [Request(cue: .wallDown, semitones: AudioStyle.revealSemitones), Request(cue: .wave)]
        // Schattenflieger (R2-A): ein hoch gestimmter Sporenpuls klingt wie ein Flügelschlag,
        // ohne neue Datei (D-082).
        case .flyerArrived: [Request(cue: .sporePuff, semitones: AudioStyle.flyerSemitones)]
        // Schildträger (R2-C): kein neuer Klang (D-082), der Treffer hell statt dumpf.
        case .deflected: [Request(cue: .hit, semitones: AudioStyle.deflectSemitones)]
        // Konter (T-3): kein neuer Klang (D-082). Stark klingt heller und doppelt, schwach dumpf.
        case .strongHit: [Request(cue: .hit, semitones: AudioStyle.strongHitSemitones),
                          Request(cue: .hit, semitones: AudioStyle.strongHitSemitones + 7)]
        case .weakHit: [Request(cue: .hit, semitones: AudioStyle.weakHitSemitones)]
        // Lawine (R2-D): kein neuer Klang (D-082). Der Steinregen tief gestimmt rollt wie
        // Schnee, die versinkende Mauer darunter ist das Grollen.
        case .avalanche: [Request(cue: .stoneImpact, semitones: AudioStyle.avalancheSemitones),
                          Request(cue: .wallDown, semitones: AudioStyle.avalancheSemitones)]
        case .user(let action): [Request(cue: cue(for: action))]
        }
    }

    static func cue(for action: UserAction) -> SoundCue {
        switch action {
        case .selectCell, .preview, .armSell: .uiTap
        case .callWave: .uiConfirm
        case .cannotAfford: .uiDeny
        }
    }

    /// „Knistern, je Sprung höher": eine Stufe je weiteres Glied, gedeckelt.
    static func boltPitch(links: Int) -> Float {
        Float(min(max(links - 1, 0), AudioStyle.boltMaxSteps)) * AudioStyle.boltStepSemitones
    }

    /// Lage nach einem Moment im Kampf, nil = Lage bleibt.
    static func mood(after moment: SoundMoment) -> MusicMood? {
        switch moment {
        case .waveStarted(let index, let count): index == count - 1 ? .finalWave : nil
        case .missionEnded(let won): won ? .victory : .defeat
        default: nil
        }
    }

    /// Bedientöne nur im eigenen Spiel; die Vorführung bedient niemand.
    static func isUserFeedback(_ moment: SoundMoment) -> Bool {
        if case .user = moment { return true }
        return false
    }
}
