import AVFoundation
import UIKit

/// Spielt Klänge und Musik mit AVFoundation (Konzept p2-3, „Engine").
///
/// Klänge: ein `AVAudioEngine`, vorbereitete Spieler mit je einem Varispeed für
/// die Tonhöhe, alle Klänge beim Start als Puffer im Speicher. Musik: zwei
/// `AVAudioPlayer` mit Überblendung, weil sie gestreamt und nahtlos geschleift
/// wird. Fehlt Ton (Simulator ohne Ausgabe, Unterbrechung), bleibt das Spiel
/// unberührt: Jede Methode scheitert still und meldet es nur über `play`.
@MainActor
final class AudioEngine: SoundOutput {
    /// Erst da, wenn der Aufbau abseits des Hauptfadens fertig ist (D-511).
    /// Bis dahin scheitert jeder Klang still, wie ohne Ausgabe.
    private var graph: AudioGraph?
    /// Bis wann ein Spieler belegt ist. Auf der Hauptschleife geführt statt über
    /// Rückrufe aus dem Audiofaden, die unter Swift 6 erst umständlich zurück müssten.
    private var busyUntil: [Double] = []
    private var music: AVAudioPlayer?
    /// Vorab geöffnete Stücke je Datei (L-1, D-305); ein Wechsel nimmt sie von hier.
    private var prepared: [String: AVAudioPlayer] = [:]
    /// Ausblendende Stücke, bis ihre Blende vorbei ist.
    private var fading: [(player: AVAudioPlayer, until: Double)] = []
    private var musicTarget: Float = 0
    private var soundVolume: Float = 1
    private var suspended = false
    private var observers: [NSObjectProtocol] = []
    private var waiting: [@MainActor () -> Void] = []

    /// Sitzung aktivieren, Klänge entpacken und die Engine starten wartet auf
    /// den Audiodienst. Unter iOS 27 meldet das System das auf dem Hauptfaden als
    /// Hängegefahr, und auf ausgelasteten Simulatoren stand die App dabei
    /// sekundenlang: XCUITest sah „has not loaded accessibility“ und „Failed to
    /// launch“ (CI Dezember 2026). Deshalb läuft der Aufbau auf einer eigenen
    /// Warteschlange; die fertige Engine übernimmt der Hauptfaden.
    init(bundle: Bundle = .main) {
        observe()
        // Die Adresse statt des Bündels über die Grenze: URL ist Sendable.
        let url = bundle.bundleURL
        DispatchQueue.global(qos: .userInitiated).async {
            let graph = AudioGraph(bundle: Bundle(url: url) ?? .main)
            Task { @MainActor in self.adopt(graph) }
        }
    }

    /// Fertig aufgebaut: Klänge spielen ab jetzt.
    var isReady: Bool { graph != nil }

    /// Ruft `body` auf, sobald die Engine fertig ist (sofort, wenn sie es schon ist).
    func whenReady(_ body: @escaping @MainActor () -> Void) {
        if graph != nil { body() } else { waiting.append(body) }
    }

    private func adopt(_ graph: AudioGraph) {
        self.graph = graph
        busyUntil = Array(repeating: 0, count: graph.players.count)
        graph.bus.outputVolume = soundVolume
        let center = NotificationCenter.default
        // Kopfhörer ab oder an: Die Engine baut ihre Ausgabe neu und hält dabei an.
        observers.append(center.addObserver(forName: .AVAudioEngineConfigurationChange, object: graph.engine,
                                            queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.start() }
        })
        if suspended {
            graph.engine.pause()
        } else if let music {
            // Musik, die vor dem Ende des Aufbaus bestellt wurde, beginnt jetzt.
            // Früher gespielt, hätte sie die Sitzung selbst auf dem Hauptfaden aktiviert.
            music.play()
            music.setVolume(audibleMusicGain, fadeDuration: AudioStyle.fadeOut)
        }
        let ready = waiting
        waiting = []
        ready.forEach { $0() }
    }

    // MARK: Klänge

    func duration(of file: String) -> Double? {
        graph?.buffers[file].map { Double($0.frameLength) / $0.format.sampleRate }
    }

    func play(file: String, gain: Float, rate: Float) -> Bool {
        guard !suspended, let graph, graph.engine.isRunning, let buffer = graph.buffers[file] else { return false }
        let now = ProcessInfo.processInfo.systemUptime
        guard let index = busyUntil.firstIndex(where: { $0 <= now }) else { return false }
        let player = graph.players[index]
        graph.speeds[index].rate = rate
        player.volume = gain
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !player.isPlaying { player.play() }
        busyUntil[index] = now + Double(buffer.frameLength) / buffer.format.sampleRate / Double(rate)
        return true
    }

    func setSoundVolume(_ volume: Float) {
        soundVolume = volume
        graph?.bus.outputVolume = volume
    }

    // MARK: Musik

    func playMusic(file: String, loops: Bool, gain: Float, fade: TimeInterval) {
        fadeAway(music, over: fade)
        music = nil
        musicTarget = gain
        guard let player = prepared.removeValue(forKey: file) ?? Self.open(file) else { return }
        // Ein vorbereiteter Spieler, der noch ausblendet, darf danach nicht gestoppt werden.
        fading.removeAll { $0.player === player }
        player.currentTime = 0
        player.numberOfLoops = loops ? -1 : 0
        player.volume = 0
        music = player
        guard !suspended, graph != nil else { return }
        player.play()
        player.setVolume(audibleMusicGain, fadeDuration: fade)
    }

    func prepareMusic(files: [String]) {
        for file in files where prepared[file] == nil {
            if let player = Self.open(file) { prepared[file] = player }
        }
    }

    private static func open(_ file: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: file, withExtension: nil),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.volume = 0
        player.prepareToPlay()
        return player
    }

    func setMusicGain(_ gain: Float, fade: TimeInterval) {
        musicTarget = gain
        music?.setVolume(audibleMusicGain, fadeDuration: fade)
    }

    func stopMusic(fade: TimeInterval) {
        fadeAway(music, over: fade)
        music = nil
    }

    /// Eigene Musik wird bei konkurrierender, nicht mischbarer Audioausgabe gedämpft.
    /// Die Session-Kategorie `.playback` ignoriert den iPhone-Stummmodus; die
    /// Lautstärke bleibt über Hardwaretasten und In-Game-Regler steuerbar.
    private var audibleMusicGain: Float {
        AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint ? 0 : musicTarget
    }

    private func fadeAway(_ player: AVAudioPlayer?, over fade: TimeInterval) {
        guard let player else { return }
        player.setVolume(0, fadeDuration: fade)
        fading.append((player, ProcessInfo.processInfo.systemUptime + fade))
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(fade))
            self?.stopFaded()
        }
    }

    private func stopFaded() {
        let now = ProcessInfo.processInfo.systemUptime
        for entry in fading where entry.until <= now { entry.player.stop() }
        fading.removeAll { $0.until <= now }
    }

    // MARK: Lebenslauf

    func suspend() {
        guard !suspended else { return }
        suspended = true
        graph?.players.forEach { $0.stop() }
        busyUntil = busyUntil.map { _ in 0 }
        music?.pause()
        graph?.engine.pause()
    }

    func resume() {
        guard suspended else { return }
        suspended = false
        start()
        guard graph != nil, let music else { return }
        music.play()
        music.setVolume(audibleMusicGain, fadeDuration: AudioStyle.fadeOut)
    }

    private func start() {
        guard let engine = graph?.engine, !engine.isRunning else { return }
        engine.prepare()
        try? engine.start()
    }

    private func observe() {
        let center = NotificationCenter.default
        // Anruf, Siri, Wecker: Die Engine steht danach; beim Ende wieder anlaufen.
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil,
                                            queue: .main) { [weak self] note in
            let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            let began = raw == AVAudioSession.InterruptionType.began.rawValue
            MainActor.assumeIsolated {
                if began { self?.suspend() } else { self?.resume() }
            }
        })
        // Fremde Musik beginnt oder endet: Spielmusik passt sich an.
        observers.append(center.addObserver(forName: AVAudioSession.silenceSecondaryAudioHintNotification,
                                            object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.music?.setVolume(self.audibleMusicGain, fadeDuration: AudioStyle.fadeOut)
            }
        })
    }
}

/// Die Klangmaschine, gebaut abseits des Hauptfadens (D-511). Nach `init`
/// fasst nur noch der Hauptfaden sie an; die Übergabe geschieht genau einmal
/// über eine Aufgabe auf dem Hauptakteur. Deshalb `@unchecked Sendable`: AVFoundation
/// markiert seine Typen nicht, die Grenze ist hier die Übergabe.
private final class AudioGraph: @unchecked Sendable {
    let engine = AVAudioEngine()
    let bus = AVAudioMixerNode()
    private(set) var players: [AVAudioPlayerNode] = []
    private(set) var speeds: [AVAudioUnitVarispeed] = []
    private(set) var buffers: [String: AVAudioPCMBuffer] = [:]

    init(bundle: Bundle) {
        Self.configureSession()
        loadBuffers(from: bundle)
        buildGraph()
        engine.prepare()
        try? engine.start()
    }

    private static func configureSession() {
        // `.playback`: Spielaudio bleibt auch bei aktiviertem iPhone-Stummmodus hörbar.
        // `.mixWithOthers`: Andere Audio-Apps werden nicht unnötig unterbrochen.
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Audio darf das Spiel nicht blockieren; der Fehler bleibt im Debug-Log sichtbar.
            #if DEBUG
            NSLog("[Oddlings][Audio] AVAudioSession konnte nicht aktiviert werden: %@", error.localizedDescription)
            #endif
        }
    }

    private func loadBuffers(from bundle: Bundle) {
        for cue in SoundCue.allCases {
            for file in cue.files {
                guard let url = bundle.url(forResource: file, withExtension: nil),
                      let audio = try? AVAudioFile(forReading: url),
                      let buffer = AVAudioPCMBuffer(pcmFormat: audio.processingFormat,
                                                    frameCapacity: AVAudioFrameCount(audio.length)),
                      (try? audio.read(into: buffer)) != nil else { continue }
                buffers[file] = buffer
            }
        }
    }

    private func buildGraph() {
        // Alle Klänge sind Mono mit 44,1 kHz (tools/ton/ton_bauen.py).
        let format = buffers.values.first?.format
            ?? AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)
        engine.attach(bus)
        engine.connect(bus, to: engine.mainMixerNode, format: nil)
        for _ in 0..<AudioStyle.voices {
            let player = AVAudioPlayerNode()
            let speed = AVAudioUnitVarispeed()
            engine.attach(player)
            engine.attach(speed)
            engine.connect(player, to: speed, format: format)
            engine.connect(speed, to: bus, format: format)
            players.append(player)
            speeds.append(speed)
        }
    }
}
