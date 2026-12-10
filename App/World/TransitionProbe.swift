import QuartzCore
import SwiftUI

/// Bildzeiten der Fahrt zwischen Welt und Region (W-2, D-570). Ein Bildtakt (`CADisplayLink`)
/// zählt jede Bildzeit der Fahrt samt Schnitt und Ankunft. Er läuft nur, wenn jemand misst:
/// im End-zu-End-Test mit `--e2e-flugmessung` (Debug-Bau) oder am Gerät mit dem Schalter
/// „Bildrate“ in den Einstellungen (L-1, D-303). Sonst kostet die Probe nichts.
@MainActor
@Observable
final class TransitionProbe {
    static let shared = TransitionProbe()
    static let argument = "--e2e-flugmessung"

    /// Alle gemessenen Fahrten, durch „ | “ getrennt, die neueste zuletzt (für den Test).
    private(set) var summary = "keine Fahrt"
    /// Die neueste Fahrt und ihre Nummer; die Anzeige am Gerät blendet sie kurz ein.
    private(set) var latest: Measurement?
    private(set) var latestNumber = 0

    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var ticker: Ticker?
    @ObservationIgnored private var lastTimestamp: CFTimeInterval = 0
    @ObservationIgnored private var stats = FrameStats()
    @ObservationIgnored private var name = ""
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var results: [String] = []

    struct Measurement: Equatable {
        let name: String
        let stats: FrameStats
    }

    /// Im Test unsichtbar als Zugänglichkeitstext, am Gerät als Tafel.
    static var isTestRun: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains(argument)
        #else
        false
        #endif
    }

    static var isEnabled: Bool { isTestRun || AppSettings.frameMeter() }

    /// Beginnt eine Messung von `seconds` Sekunden; eine laufende endet vorher.
    func begin(_ name: String, seconds: Double) {
        guard Self.isEnabled else { return }
        finish()
        self.name = name
        stats = FrameStats()
        lastTimestamp = 0
        let ticker = Ticker(probe: self)
        let link = CADisplayLink(target: ticker, selector: #selector(Ticker.tick(_:)))
        link.add(to: .main, forMode: .common)
        self.ticker = ticker
        self.link = link
        generation += 1
        let current = generation
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard let self, self.generation == current else { return }
            self.finish()
        }
    }

    fileprivate func tick(_ timestamp: CFTimeInterval) {
        if lastTimestamp > 0 { stats.add(timestamp - lastTimestamp) }
        lastTimestamp = timestamp
    }

    private func finish() {
        guard let link else { return }
        link.invalidate()
        self.link = nil
        ticker = nil
        let measurement = Measurement(name: name, stats: stats)
        results.append(WorldTexts.flightStats(measurement.name, measurement.stats))
        summary = results.joined(separator: " | ")
        latest = measurement
        latestNumber += 1
    }
}

/// Ziel des Bildtakts; hält die Probe nur schwach, damit kein Kreis entsteht.
@MainActor
private final class Ticker: NSObject {
    weak var probe: TransitionProbe?

    init(probe: TransitionProbe) { self.probe = probe }

    @objc func tick(_ link: CADisplayLink) {
        probe?.tick(link.timestamp)
    }
}

/// Ergebnis der Fahrt: im Test eine unsichtbare Zeile `world.flight.stats` (wie `fx.stats`
/// im Kampf), am Gerät mit „Bildrate“ eine Tafel unten links, die nach der Fahrt
/// `WorldStyle.flightMeterShown` Sekunden steht.
struct TransitionStatsOverlay: View {
    @State private var showsMeter = false

    var body: some View {
        let probe = TransitionProbe.shared
        ZStack(alignment: .bottomLeading) {
            if TransitionProbe.isTestRun {
                Text(probe.summary)
                    .font(.system(size: 6))
                    .opacity(0.02)
                    .accessibilityIdentifier("world.flight.stats")
            } else if showsMeter, let latest = probe.latest {
                Text(WorldTexts.flightMeter(latest.name, latest.stats))
                    .font(UITheme.body(12))
                    .monospacedDigit()
                    .foregroundStyle(latest.stats.hitches > 0 ? UITheme.goldFace : UITheme.parchment)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(UITheme.outline.opacity(0.7), in: RoundedRectangle(cornerRadius: 6))
                    .padding(WorldStyle.flightMeterInset)
                    .accessibilityIdentifier("world.flight.meter")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .allowsHitTesting(false)
        .task(id: probe.latestNumber) {
            guard probe.latestNumber > 0 else { return }
            showsMeter = true
            try? await Task.sleep(for: .seconds(WorldStyle.flightMeterShown))
            if !Task.isCancelled { showsMeter = false }
        }
    }
}
