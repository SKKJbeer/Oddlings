import OddlingsCore
import SpriteKit
import SwiftUI

/// Eine Mission, gespielt oder vom Mitspieler vorgeführt.
///
/// Die Karte füllt den Bildschirm, die Kopfleiste schwebt als Schilder darüber
/// (D-180). Szene und Baumenü teilen sich genau einen Rahmen, damit
/// `BoardLayout.battle` in beiden dieselbe Zelle findet.
struct BattleView: View {
    enum Mode { case play, watch }

    @State private var scene: BattleScene
    @State private var controller: BattleController
    @State private var safeArea = EdgeInsets()
    /// Bildrate unten links (Einstellungen, L-1, D-303); beim Öffnen gelesen.
    @State private var showFrameMeter = AppSettings.frameMeter()
    private let config: BalanceConfig
    @Environment(\.scenePhase) private var scenePhase
    var onClose: () -> Void

    /// Meldet ein Ergebnis an den Aufrufer (Fortschritt, R-1), mit den Leben,
    /// die übrig sind, und bekommt die Zeile für die Ergebnistafel zurück (Erz, R-7b).
    /// Beim Zuschauen bleibt es leer: Eine Vorführung ist kein Sieg.
    var onFinish: ((Outcome, Int) -> String?)?

    /// Bekommt Startwert und Zustand, wenn die App in den Hintergrund geht, damit
    /// die Mission einen Neustart der App übersteht (P2-2).
    var onSuspend: ((UInt64, GameState) -> Void)?

    /// `intro`: Diese Mission zeigt die stillen Zeichen des Einstiegs (P2-8).
    /// `race`: Volk des Avatars; bestimmt, wer auf dem Wachturm steht (D-185).
    init(mission config: BalanceConfig, mode: Mode, resume: AppFlow.ResumePlan? = nil, intro: Bool = false,
         race: Race? = nil, onClose: @escaping () -> Void, onSuspend: ((UInt64, GameState) -> Void)? = nil,
         onFinish: ((Outcome, Int) -> String?)? = nil) {
        self.onClose = onClose
        self.onSuspend = onSuspend
        self.onFinish = onFinish
        var autoplay = mode == .watch
        #if DEBUG
        // Der Mitspieler baut auch im eigenen Spiel, damit ein Oberflächentest
        // einen echten Sieg samt Speichern durchspielen kann.
        autoplay = autoplay || ProcessInfo.processInfo.arguments.contains("--e2e-mitspieler")
        #endif
        var config = config
        #if DEBUG
        if let delay = Self.testFirstWaveDelay { config.mission.firstWaveDelay = delay }
        if let cooldown = Self.testCooldown { config.ability?.cooldown = cooldown }
        // `--e2e-bosswelle`: nur die letzte Welle, damit ein Test den Boss in
        // Sekunden statt in zehn Wellen erreicht.
        // `--e2e-veteran`: Lastprobe der CI (L-1) auf der schwereren Stufe.
        if ProcessInfo.processInfo.arguments.contains("--e2e-veteran"), let veteran = config.veteranStage() {
            config = veteran
        }
        if ProcessInfo.processInfo.arguments.contains("--e2e-bosswelle"), let last = config.waves.last {
            config.waves = [last]
        }
        // `--e2e-ab-welle N`: beginnt bei Welle N, damit ein Test eine späte Neuheit
        // (Flieger ab Welle 3 in 2-2) sieht, ohne dass ein langsamer Simulator die
        // Wellen davor erst durchspielen muss.
        if let first = Self.testFirstWave, first > 1, first <= config.waves.count {
            config.waves = Array(config.waves.dropFirst(first - 1))
            // Die Lawine zählt ihre Welle mit (D-411); liegt sie davor, geht sie mit der ersten ab.
            if let wave = config.map.avalanche?.wave { config.map.avalanche?.wave = max(1, wave - (first - 1)) }
        }
        #endif
        self.config = config
        let model = BattleModel(config: config, seed: resume?.seed ?? 1, autoplay: autoplay, resume: resume?.state)
        #if DEBUG
        model.timeScale = Self.testTimeScale ?? 1
        #endif
        let controller = BattleController(model: model, interactive: mode == .play, intro: intro)
        if let resume { controller.startPaused(notice: resume.notice) }
        let scene = BattleScene(model: model, guardFigure: GuardFigure(race: Self.testElves ? .elves : race))
        scene.controller = controller
        let audio = AudioDirector.shared
        scene.audio = audio
        if mode == .play { controller.sounds = { audio.play($0) } }
        _scene = State(initialValue: scene)
        _controller = State(initialValue: controller)
    }

    /// E2E: Elfenschütze ohne Avatar (A-5 Teil 3).
    private static var testElves: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("--e2e-elfen")
        #else
        false
        #endif
    }

    var body: some View {
        ZStack {
            Color(uiColor: BattleStyle.background).ignoresSafeArea()
            // Die Karte reicht bis an jeden Rand (D-180). Oben hält `BoardLayout`
            // den Rand `BattleStyle.boardTop` frei; dort liegt der gemalte Überstand
            // des Kampfplatzes, und darüber schweben die Schilder der Kopfleiste.
            ZStack {
                SpriteView(scene: scene, preferredFramesPerSecond: 60, options: [.ignoresSiblingOrder])
                // Wer als Nächstes kommt (A-2, D-159), hängt unter „Welle n“.
                // Solange der Pfeil des Einstiegs auf „Welle 1“ zeigt (P2-8), hat er den Platz.
                if controller.canCallNextWave, controller.guide.shown != .wave, let forecast = controller.forecast {
                    WaveForecastTag(forecast: forecast)
                        .padding(.top, BattleStyle.boardTop)
                        .padding(.trailing, safeArea.trailing + BattleStyle.forecastTrailing)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
                RingMenu(controller: controller, insets: boardInsets)
                if let boss = controller.boss {
                    BossBar(status: boss)
                        .padding(.top, BattleStyle.boardTop)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
                // Nach dem Ende gibt es nichts mehr zu werfen; die Ergebnistafel liegt darüber.
                if controller.hasAbility && !controller.isFinished {
                    AbilityButton(controller: controller)
                        .padding(.trailing, safeArea.trailing + BattleStyle.hudMargin)
                        .padding(.bottom, safeArea.bottom + BattleStyle.hudMargin)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                }
                if showFrameMeter {
                    FrameMeterView(meter: scene.meter, mission: config.mission.id, wave: controller.wave)
                        .padding(.leading, safeArea.leading + BattleStyle.hudMargin)
                        .padding(.bottom, safeArea.bottom + BattleStyle.hudMargin)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                        .allowsHitTesting(false)
                }
                #if DEBUG
                FxStatsOverlay(scene: scene)
                GuideStateOverlay(guide: controller.guide)
                #endif
            }
            .ignoresSafeArea()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("battle.board")
            .accessibilityHint(controller.guide.shown.name == "build" ? BattleTexts.guideBuild : "")
            // Tafeln liegen unter der Leiste: Pause und Tempo bleiben bedienbar.
            BattleOverlay(controller: controller, onRestart: { scene.restart() }, onClose: onClose)
                .padding(.top, BattleStyle.boardTop)
                .ignoresSafeArea(edges: [.horizontal, .bottom])
            BattleTopBar(controller: controller, onClose: onClose)
                .padding([.horizontal, .top], BattleStyle.hudMargin)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .onGeometryChange(for: EdgeInsets.self) { $0.safeAreaInsets } action: { safeArea = $0 }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { controller.pauseForBackground() }
            // Erst im Hintergrund sichern, nicht schon bei `.inactive` (Kontrollzentrum):
            // iOS meldet `.background` vor jedem Beenden aus dem Hintergrund.
            if phase == .background, controller.isSuspendable {
                onSuspend?(controller.model.seed, controller.model.state)
            }
        }
        .onAppear { AudioDirector.shared.startBattle() }
        .onChange(of: controller.paused) { _, paused in AudioDirector.shared.setPaused(paused) }
        .onChange(of: controller.shownOutcome) { _, outcome in
            if let outcome { controller.reward = onFinish?(outcome, controller.lives) }
        }
    }

    /// Die Karte reicht unter Kamera, Home-Leiste und Kopfleiste; das
    /// Kreismenü darf dort nicht liegen (D-180).
    private var boardInsets: HudLayout.Insets {
        HudLayout.Insets(top: safeArea.top + BattleStyle.boardTop, left: safeArea.leading,
                         bottom: safeArea.bottom, right: safeArea.trailing)
    }

    #if DEBUG
    /// `--e2e-zeitraffer N` aus den End-zu-End-Tests. Nur im Debug-Bau, damit
    /// kein ausgelieferter Bau einen Schalter für das Spieltempo hat.
    private static var testTimeScale: Double? { positiveArgument(after: "--e2e-zeitraffer") }

    /// `--e2e-erste-welle N`: Tests, die nur bauen und bedienen, halten die
    /// erste Welle zurück. Sonst hängt ihr Ergebnis davon ab, ob der Rechner
    /// schneller ist als die Wartezeit der Mission (Beute wäre Gold, ein Leck
    /// eine Niederlage).
    private static var testFirstWaveDelay: Double? { positiveArgument(after: "--e2e-erste-welle") }

    /// `--e2e-ab-welle N` (siehe oben), als ganze Zahl.
    private static var testFirstWave: Int? { positiveArgument(after: "--e2e-ab-welle").map { Int($0) } }

    /// `--e2e-abklingzeit N`: Der Zustand „lädt" dauert sonst nur die
    /// Abklingzeit lang. Wartet XCTest nach einem Tippen auf Ruhe in der App,
    /// kann er auf einem langsamen Läufer vorbei sein, bevor der Test ihn
    /// abliest (so auf PR #42 und #43 gesehen: der Test brauchte 52 statt 17 s).
    private static var testCooldown: Double? { positiveArgument(after: "--e2e-abklingzeit") }

    private static func positiveArgument(after flag: String) -> Double? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return Double(arguments[index + 1]).flatMap { $0 > 0 && $0.isFinite ? $0 : nil }
    }
    #endif
}

/// Festungsfähigkeit unten rechts (D-033), Bild je Volk (07). Schlichter Platzhalter, bis die Oberfläche
/// den Knopf mit Ladering und Zielansicht nach 07 liefert; die Kennung bleibt.
private struct AbilityButton: View {
    let controller: BattleController

    var body: some View {
        Button(action: controller.toggleAim) {
            RingButtonFace(highlighted: controller.aiming, tint: UITheme.parchment, size: BattleStyle.tapTarget) {
                Image(systemName: controller.abilitySymbol)
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(UITheme.cream)
                    .opacity(controller.abilityReady ? 1 : 0.35 + 0.65 * controller.abilityCharge)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(controller.abilityName)
        .accessibilityValue(BattleTexts.abilityState(ready: controller.abilityReady, aiming: controller.aiming,
                                                     charge: controller.abilityCharge))
        .accessibilityIdentifier("ability")
    }
}
