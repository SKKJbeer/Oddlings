import Foundation
import Observation
import os

/// Rechenzeit eines Bildes in Abschnitten (L-1, D-301). Jeder Abschnitt steht
/// zusätzlich als Signpost im Protokoll (Kategorie „Bild“), damit Instruments
/// am Gerät zeigt, welcher Teil eines Rucklers lange lief. Ausgeschaltete
/// Signposts kosten nichts; geschrieben werden nur Abschnittsnamen, keine
/// Spieldaten.
@MainActor
final class FrameProfile {
    enum Phase: Int, CaseIterable {
        /// Simulationstakte dieses Bildes.
        case simulation
        /// Effekte und Klänge zu den Ereignissen.
        case events
        /// Figuren, Türme und Zielen nach dem Zustand.
        case sync
        /// Effekt-Uhr: laufende Bewegungen.
        case effects
        /// Oberfläche, Auswahl, Bauplätze, Hinweise.
        case interface

        var name: String {
            switch self {
            case .simulation: "Simulation"
            case .events: "Ereignisse"
            case .sync: "Abgleich"
            case .effects: "Effekte"
            case .interface: "Oberfläche"
            }
        }
    }

    /// Was in einem Bild geschah, für die Zuordnung eines Rucklers.
    struct Frame: Equatable {
        var phaseMS = [Double](repeating: 0, count: Phase.allCases.count)
        var events = 0
        var enemies = 0
        /// Gegnerarten, die in diesem Bild zum ersten Mal in der Szene standen.
        var newKinds: [String] = []
        /// Neue Musik in diesem Bild (Schlusswelle, Sieg, Niederlage).
        var musicChanged = false
        var totalMS: Double { phaseMS.reduce(0, +) }
        /// Der längste Abschnitt, nil in einem leeren Bild.
        var slowest: Phase? {
            guard let index = phaseMS.indices.max(by: { phaseMS[$0] < phaseMS[$1] }), phaseMS[index] > 0 else { return nil }
            return Phase(rawValue: index)
        }
    }

    static let signposter = OSSignposter(subsystem: "de.skkjbeer.oddlings", category: "Bild")

    /// Das zuletzt fertige Bild und das laufende.
    private(set) var last = Frame()
    private var current = Frame()

    func begin() { current = Frame() }

    func end(events: Int, enemies: Int) {
        current.events = events
        current.enemies = enemies
        last = current
    }

    func note(newKind kind: String) { current.newKinds.append(kind) }
    func noteMusicChanged() { current.musicChanged = true }

    func measure<T>(_ phase: Phase, _ body: () -> T) -> T {
        let signposter = Self.signposter
        let state: OSSignpostIntervalState
        // Der Name muss ein StaticString sein; je Abschnitt ein eigener Zweig.
        switch phase {
        case .simulation: state = signposter.beginInterval("Simulation")
        case .events: state = signposter.beginInterval("Ereignisse")
        case .sync: state = signposter.beginInterval("Abgleich")
        case .effects: state = signposter.beginInterval("Effekte")
        case .interface: state = signposter.beginInterval("Oberfläche")
        }
        let start = DispatchTime.now().uptimeNanoseconds
        let result = body()
        current.phaseMS[phase.rawValue] += Double(DispatchTime.now().uptimeNanoseconds - start) / 1_000_000
        switch phase {
        case .simulation: signposter.endInterval("Simulation", state)
        case .events: signposter.endInterval("Ereignisse", state)
        case .sync: signposter.endInterval("Abgleich", state)
        case .effects: signposter.endInterval("Effekte", state)
        case .interface: signposter.endInterval("Oberfläche", state)
        }
        return result
    }
}

/// Bildrate für die Anzeige am Gerät (L-1, D-303): Einstellungen →
/// „Bildrate“. Zählt über die ganze Schlacht und meldet der Oberfläche nur
/// zweimal je Sekunde, damit die Anzeige selbst nichts kostet.
@MainActor
@Observable
final class FrameMeter {
    /// Bilder je Sekunde im letzten Abschnitt der Anzeige.
    private(set) var fps: Double = 0
    private(set) var stutters = 0
    private(set) var hitches = 0
    private(set) var worstMS: Double = 0
    /// Rechenzeit der Szene im letzten Bild (ohne Zeichnen), in ms.
    private(set) var sceneMS: Double = 0

    @ObservationIgnored private var stats = FrameStats()
    @ObservationIgnored private var windowFrames = 0
    @ObservationIgnored private var windowTime: Double = 0
    /// Aufbau und erste Bilder zählen nicht als Ruckler im Spiel.
    @ObservationIgnored private var warmup: Double = 0

    func add(_ frameTime: Double, sceneMS: Double) {
        guard frameTime > 0 else { return }
        if warmup < BattleStyle.frameMeterWarmup {
            warmup += frameTime
            return
        }
        stats.add(frameTime)
        windowFrames += 1
        windowTime += frameTime
        guard windowTime >= BattleStyle.frameMeterInterval else { return }
        fps = Double(windowFrames) / windowTime
        windowFrames = 0
        windowTime = 0
        if stutters != stats.stutters { stutters = stats.stutters }
        if hitches != stats.hitches { hitches = stats.hitches }
        if worstMS != stats.worstMS { worstMS = stats.worstMS }
        self.sceneMS = sceneMS
    }

    func reset() {
        stats = FrameStats()
        windowFrames = 0
        windowTime = 0
        warmup = 0
        fps = 0
        stutters = 0
        hitches = 0
        worstMS = 0
        sceneMS = 0
    }
}
