# Werkzeug: UI-Tests ohne Zufallsausfälle

**Stand:** 10.12.2026 · **Version:** 0.86.0 · **Entscheidungen:** D-510 bis D-519

## Anlass

Seit dem Wechsel auf Xcode 27 und den iOS-27-Simulator (0.69.1) fällt in fast jedem
CI-Lauf ein anderer Oberflächentest aus; ein Neuanstoß ist danach meist grün. Steffen
und die Threads verlieren damit Stunden je Paket.

## Befund (D-510)

Ausgewertet: alle roten CI-Läufe vom 06. bis 09.12.2026 (24 Läufe, Protokolle und das
Protokoll von Shard 2 aus Lauf 48420522611).

| Meldung | Fälle | Art |
|---|---:|---|
| `Failed to terminate` (beim Neustart im Test oder vor dem nächsten) | 3 | Infrastruktur |
| `Failed to launch`, `has not loaded accessibility` | 3 Tests, einmal eine ganze Klasse | Infrastruktur |
| `Timed out while evaluating UI query`, `Failed to get matching snapshots`, `failed to scroll to visible` | 4 | Infrastruktur |
| Testläufer abgestürzt (`XCTWaiter handleStalledWait`) | 1 | Infrastruktur |
| Zusicherung im Zeitfenster verpasst (Bossleiste, Schildfunken, Einstieg, Avatarstufe) | 5 | Prüfung |

Was alle gemeinsam haben, zeigt der Ablauf eines einzelnen Falls
(`BuildAndSellE2ETests.testBuildChargesGoldAndSellRefunds`, 282 s statt sonst ~70 s):

- Der Fall beginnt mit **10 s Warten** auf das Ende der App aus dem **vorigen** Test, die
  noch mitten in einer Mission im Zeitraffer läuft, dann einem harten Beenden.
- **Start bis bedienbar: 24 s.** Dazwischen meldet iOS 27 für die App auf dem Hauptfaden
  „This method can lead to UI unresponsiveness … use the asynchronous activate/deactivate
  API“: `AVAudioSession.setActive(true)` beim Aufbau der Tonmaschine. In Shard 2 stand die
  Warnung in **31 von 32** Fällen.
- **Jede Abfrage 4 bis 37 s** (`Find the "build.watch" Button`, zweimal wiederholt, dann
  Zeitüberschreitung). Eine Abfrage braucht den Hauptfaden der App; ist er belegt, wartet
  XCUITest, und irgendwann gibt es auf.
- Im Mittel brauchte ein Fall 67 s; Shard 2 lief 35 von 50 erlaubten Minuten.

Die Ausfälle der Art „Prüfung“ sind dieselbe Ursache von der anderen Seite: Ein Test
wartet 5 bis 15 s auf ein Ereignis, und die langsame Abfrage frisst das Fenster.

**Schluss:** Kein einzelner Test ist kaputt. Die App ist im Test zu oft nicht ansprechbar,
und der Simulator räumt zwischen den Tests nicht auf. Abhilfe gehört an die Ursachen, nicht
an jeden Test einzeln, und nicht in längere Zeitgrenzen.

## Abhilfe

| D | Teil | Änderung |
|---|---|---|
| D-511 | Tonmaschine (`AudioEngine`) | Sitzung aktivieren, Klänge entpacken und Engine starten laufen auf einer eigenen Warteschlange (`AudioGraph`); der Hauptfaden übernimmt die fertige Maschine. Bis dahin scheitert ein Klang still (wie ohne Ausgabe, schon immer der Vertrag von `SoundOutput`); bestellte Musik beginnt, sobald die Maschine steht. Gilt auch für Spieler: Der Start wird auf jedem Gerät um diese Zeit schneller |
| D-512 | Testbasis `E2ETestCase` | Jede UI-Testklasse erbt davon. `tearDown` beendet die App sofort, `continueAfterFailure = false` an einer Stelle, `tapWhenReady` (da, sichtbar, bedienbar, dann tippen) für alle statt nur für die Avatar-Tests. Gedreht wird nur noch, wenn das Gerät nicht schon quer liegt. `regeln-pruefen.sh` weist eine Klasse direkt auf `XCTestCase` ab |
| D-513 | CI, Simulator | Vor den Tests hochfahren und auf `bootstatus` warten, statt den Start in den ersten Fall fallen zu lassen. Gilt auch für die App-Unit-Tests im Job `iphone`: dort startet das Hochfahren neben dem Bauen (Lauf 48456596086: „SBMainWorkspace … NotFound“, die frisch installierte App war SpringBoard beim Start unbekannt) |
| D-514 | CI, Messung | Während der Tests alle 10 s Systemlast und CPU der App, minütlich die größten Verbraucher (`build/probe/last.txt`, `verbraucher.txt`). `scripts/ui-test-bericht.py` schreibt in die Zusammenfassung jedes Laufs die langsamsten Fälle, jeden Ausfall mit Art (Infrastruktur/Prüfung) und die Last. Tests in `scripts/tests` |
| D-515 | Regel | **Kein Wiederholen roter Tests** (`-retry-tests-on-failure`, `-test-iterations`): Es macht Zufallsausfälle unsichtbar statt sie zu beheben. `regeln-pruefen.sh` hält das fest |
| D-516 | Leistungsprobe (`FxProbe`) | Ein Bild zählt erst, wenn es **nach** den 3 s Anlauf beginnt. Befund im Probelauf: das längste Bild (24,2 s vor diesem Paket, 6,3 s und 10,5 s danach) war jedes Mal das **erste** Bild der Szene (Abschnitt „Oberfläche“, Szene unter 2 ms, `second` = seine Dauer). Es begann im Anlauf, wurde aber ganz gezählt und drückte den Mittelwert unter die Grenze (24,3 fps). Die Grenze von 30 fps bleibt; Ruckler nach dem Anlauf zählen weiter voll |
| D-517 | CI, Zeitgrenze je Fall | Befund Lauf 48444009899: in Shard 1 hing **eine** Abfrage („Find guide.state“ nach `RunLoop.run` in `GuideE2ETests`) 1180 s, der zweite Versuch gelang sofort; der Shard lief in die Jobgrenze von 50 min und brach ohne Bericht ab. Jetzt `-test-timeouts-enabled YES`, 240 s je Fall (höchstens 300 s; der längste gesunde Fall braucht 90 s): ein Hänger ist ein roter Fall mit Spindump im Ergebnisbündel, der Shard läuft weiter und berichtet. Der Bericht führt ihn als Art „Hänger“. Dabei gefunden: die Lastprobe (D-514) endete nach der ersten Zeile (SIGPIPE von `ps | head` unter `pipefail`), jetzt `set +e +o pipefail` in der Probe. Offen: ob das manuelle `RunLoop.run` im Testfaden den Hänger begünstigt; erst mit Spindump entscheiden |
| D-518 | CI, Kontaktabzug | Nachtrag nach Bau 111 (Doku-PR #179, Lauf 48487720203): nach der Lastprobe M7 (keine Messung) war der Simulator aus, der Kontaktabzug scheiterte an `get_app_container`. Neuer Schritt „Simulator noch da?“ meldet einen anderen Zustand als `Booted` als Warnung mit den letzten Absturzberichten und fährt das Gerät wieder hoch. Die Lastprobe selbst wird nicht wiederholt |
| D-519 | Bericht, Stillstand | Lauf 48494972406 (Doku-PR #179): einziger roter Fall `HUDE2ETests.testForecastNamesTheEntranceInMissionSixA`, „Timed out while evaluating UI query“, schon bevor eine Welle lief (jede Abfrage 9 bis 30 s). Die Lastprobe hat genau in diesen Minuten **333 s keine Zeile** geschrieben, obwohl sie alle 10 s schreibt: der Läufer stand. Auch grüne Läufe zeigen solche Lücken (bis 371 s), sie fielen nur in keinen Fall. Der Bericht nennt jetzt die längste Lücke und ab 60 s „Läufer stand still“. Offen und beobachtet: Ursache des Stillstands auf dem Bild `xcode-27` (Kandidaten in `verbraucher.txt`: diagnosticd, Spotlight) |

### Bewusst nicht

- **Längere Zeitgrenzen** in den Tests: verschiebt das Problem, macht rote Läufe länger.
- **Animationen im Testmodus abschalten** oder „Bewegung reduzieren“ setzen: Dann prüfen
  die Tests eine App, die kein Spieler sieht; mehrere Tests prüfen gerade die Bewegung.
- **Bildtakt im Test senken** (SpriteKit 30 statt 60 Bilder): erst, wenn die Lastprobe
  zeigt, dass die App den Läufer auch nach D-511 auslastet. Dann als eigener Schritt mit
  Messung davor und danach.

## Architektur

- `AudioEngine` bleibt `@MainActor`. Neu ist `AudioGraph` (`@unchecked Sendable`), das
  einmal auf einer globalen Warteschlange gebaut und per Aufgabe auf dem Hauptakteur
  übergeben wird; danach fasst nur der Hauptfaden es an. Über die Grenze geht die
  Bündeladresse (URL), nicht das Bündel.
- `AudioEngine.isReady`, `whenReady(_:)` für Tests; die Spiellogik braucht beides nicht.
- `E2ETestCase` liegt in `AppUITests/`, `E2EApp.shutDown` daneben in `E2EApp`.

## Sicherheit

Keine neuen Rechte, keine neuen Abhängigkeiten. Die Lastprobe liest nur Prozessliste und
Systemlast des Läufers.

## Testplan

- App-Test `AudioDirectorTests.testEngineBuildsOffTheMainThreadAndPlaysOnceReady`: `init`
  kehrt vor dem Aufbau zurück, davor scheitert ein Klang still, danach ruft `whenReady`
  sofort. `testAudioSessionIgnoresTheHardwareSilentSwitch` wartet auf den Aufbau.
- `scripts/tests/test_ui_test_bericht.py`: Einlesen, Einordnen, Reihenfolge, Lastprobe
  (einmal rot gesehen mit „alles ist Infrastruktur“).
- `regeln-pruefen.sh` einmal rot gesehen mit einer Klasse auf `XCTestCase`.
- App-Tests `FxProbeTests`: ein erstes Bild von 10,4 s bleibt im Anlauf (rot vor D-516),
  ein langes Bild nach dem Anlauf zählt weiter als Ruckler.
- `scripts/tests/test_ui_test_bericht.py`: Zeitüberschreitung eines Falls ist „Hänger“
  (rot gesehen vor D-517); eine Lücke von 333 s in der Lastprobe heißt „Läufer stand still“
  (rot gesehen vor D-519).
- **Abnahme:** drei volle CI-Läufe desselben Stands hintereinander grün ohne Neuanstoß, und
  die mittlere Falldauer sinkt deutlich unter die 67 s von Lauf 48420522611 (Zahlen im
  Bericht jedes Laufs).
