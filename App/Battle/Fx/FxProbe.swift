#if DEBUG
import Foundation

/// Leistungsprobe für den CI-Probelauf (`--fx-messung`, nur Debug-Bau): misst
/// nach dem Anlaufen eine Weile die Bildzeiten und schreibt Mittelwert, längstes
/// Bild, Perzentile, Stocker und Ruckler nach `Documents/fx-messung.json`. Zu
/// jedem Ruckler steht, was im Bild davor geschah (L-1, D-302): welcher Abschnitt
/// am längsten rechnete, wie viele Ereignisse, ob eine Gegnerart zum ersten Mal
/// kam oder die Musik wechselte. Die CI liest die Datei aus dem Simulator
/// (ci.yml, „Probelauf im Simulator“ und „Lastprobe“).
@MainActor
final class FxProbe {
    static let argument = "--fx-messung"
    /// Messdauer in Sekunden, sonst `window`.
    static let secondsArgument = "--fx-messung-sekunden"
    static let fileName = "fx-messung.json"
    /// Laden der Texturen und erste Bilder zählen nicht mit. Gezählt wird ein
    /// Bild nur, wenn es nach dieser Zeit beginnt: das erste Bild einer Szene
    /// kann im Simulator mehrere Sekunden dauern (Vorladen, D-301) und lief
    /// sonst über die Anlaufzeit hinaus mit in die Messung (D-516).
    static let warmup: Double = 3
    private static let window: Double = 20
    /// So viele Ruckler stehen einzeln in der Datei.
    private static let listed = 30

    private let mission: String
    private let seconds: Double
    private var elapsed: Double = 0
    private(set) var stats = FrameStats()
    private(set) var hitches: [[String: Any]] = []
    private var maxEnemies = 0
    private var lastWave = 0
    private(set) var written = false

    init(mission: String, seconds: Double = FxProbe.window) {
        self.mission = mission
        self.seconds = seconds
    }

    static func fromArguments(mission: String) -> FxProbe? {
        let arguments = ProcessInfo.processInfo.arguments
        guard arguments.contains(argument) else { return nil }
        var seconds = window
        if let index = arguments.firstIndex(of: secondsArgument), index + 1 < arguments.count,
           let value = Double(arguments[index + 1]), value > 0, value.isFinite {
            seconds = value
        }
        return FxProbe(mission: mission, seconds: seconds)
    }

    /// `previous`: das Bild, dessen Rechnen und Zeichnen diese Bildzeit füllte.
    func add(_ frameTime: Double, previous: FrameProfile.Frame, wave: Int) {
        guard !written, frameTime > 0 else { return }
        let began = elapsed
        elapsed += frameTime
        guard began >= Self.warmup else { return }
        stats.add(frameTime)
        maxEnemies = max(maxEnemies, previous.enemies)
        lastWave = wave
        if frameTime * 1000 > FxStyle.hitchMS, hitches.count < Self.listed {
            hitches.append([
                "second": (elapsed * 10).rounded() / 10,
                "wave": wave,
                "frameMS": (frameTime * 10_000).rounded() / 10,
                "sceneMS": (previous.totalMS * 10).rounded() / 10,
                "slowest": previous.slowest?.name ?? "-",
                "events": previous.events,
                "enemies": previous.enemies,
                "newKinds": previous.newKinds,
                "music": previous.musicChanged,
            ])
        }
        if elapsed >= Self.warmup + seconds { write() }
    }

    private func write() {
        written = true
        let result: [String: Any] = [
            "mission": mission,
            "averageFPS": stats.averageFPS,
            "worstFrameMS": stats.worstMS,
            "p95MS": stats.percentileMS(0.95),
            "p99MS": stats.percentileMS(0.99),
            "stutters": stats.stutters,
            "hitches": stats.hitches,
            "frames": Double(stats.frames),
            "maxEnemies": maxEnemies,
            "lastWave": lastWave,
            "hitchList": hitches,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: result, options: [.sortedKeys, .prettyPrinted]),
              let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        try? data.write(to: folder.appendingPathComponent(Self.fileName))
    }
}
#endif
