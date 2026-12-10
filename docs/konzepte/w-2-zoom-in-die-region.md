# W-2 Zoom in die Region: flüssig und eindrucksvoll

Version 0.92.0 · Entscheidungen D-570 bis D-579 · Stand 10.12.2026 · [VORSCHLAG], wartet auf Karte S58

## 1. Anlass

Steffen zu Bau 112 (10.12.2026): „ok schon ganz geil zoomen wenn man in einer welt wird noch
cooler sein. es war auch etwas laggy daraus muss man nochmal arbeiten.“ Der Flug von der
Weltkarte in eine Region gefällt im Grundsatz, ruckelt aber und soll mehr hermachen.

Bezug: die Fahrt hinein aus W-1 ([Konzept Region 2 und Weltkarte, 3.3](region-2-und-weltkarte.md),
D-345, D-350), Match-Cut auf die randlose Regionskarte aus V-1 (D-472).

## 2. Befund am Code (ohne Messung am Gerät)

Die Fahrt läuft heute so: `TimelineView(.animation)` rechnet jedes Bild die ganze Weltkarte neu,
vergrößert sie mit `scaleEffect` bis auf die Region, legt zwei Vordergrundwolken mit wachsender
Unschärfe darüber und blendet bis 0,9 s auf Weiß. Am Höhepunkt wechselt der Schirm auf die
Regionskarte, die das Weiß in 0,45 s wieder klärt.

Wahrscheinliche Ruckelquellen, nach erwartetem Gewicht:

| # | Quelle | Warum teuer |
|---|---|---|
| R1 | **Regionskarte wird erst am Schnitt geladen** | `Image("map_region0N")` (2400 × 1500 JPEG) wird beim ersten Zeichnen auf dem Hauptfaden entpackt, genau im Moment des Schnitts. Dazu baut sich die ganze `CampaignMapView` auf. |
| R2 | **Graue Regionen jedes Bild neu** | Je gesperrter Region wird das ganze Weltbild entsättigt, abgedunkelt und durch eine weichgezeichnete Maske gestanzt. Bei drei gesperrten Regionen drei Bildschirmdurchgänge mit Unschärfe pro Bild. |
| R3 | **Wolken mit wechselnder Unschärfe** | `.blur(radius: 2 + progress · 6)` auf einer Ebene über dem ganzen Schirm; ein neuer Radius heißt jedes Bild einen neuen Weichzeichner. |
| R4 | **Ganzer Baum jedes Bild** | Die Zeitleiste wertet Knöpfe, Wege, Wolkenbänke und Beschriftungen in jedem Bild neu aus, obwohl sich während der Fahrt nur die Kamera bewegt. |

Und ein Bildfehler, der den Übergang billiger wirken lässt, als er ist: Die Kamera vergrößert das
Weltbild etwa vierfach. Kurz vor dem Weiß ist das Land unscharf, die gemalte Regionskarte darunter
wäre gestochen scharf. Das Weiß verdeckt genau diesen Sprung.

## 3. Messung zuerst (D-570)

Ohne Zahl kein „flüssig“. Deshalb vor jeder Änderung:

- **`TransitionProbe`** (nur Debug): ein `CADisplayLink` zählt während jeder Fahrt die Bildzeiten,
  dazu den längsten Abstand und die Zahl der Bilder über 25 ms (doppelte Bildzeit bei 60 Hz bzw.
  dreifache bei 120 Hz). Ergebnis als Zugänglichkeitstext `world.flight.stats`, wie `fx.stats` im Kampf.
- **E2E** `WorldFlightE2ETests`: fliegt hinein und heraus und hängt die Zahlen an. Der CI-Bericht
  nennt sie. Grenze im Simulator vorerst nur als Bericht, nicht als Rot: Simulatorzahlen schwanken
  mit der Last (siehe D-474).
- **Signposts** „Weltflug“ (Phase Fahrt, Schnitt, Ankunft) für Instruments am Gerät.
- **Schalter „Bildrate“** (L-1, D-303) zeigt die Anzeige auch auf Welt- und Regionskarte, damit
  Steffen am iPhone selbst nachsieht.

Gemessen wird vor und nach jeder Abhilfe; der PR nennt beide Zahlen.

## 4. Ruckler beheben (D-571)

| Quelle | Abhilfe |
|---|---|
| R1 | Beim Antippen der Region (0,0 s) wird ihr Bild im Hintergrund entpackt (`byPreparingForDisplay`) und in einem kleinen `MapImageCache` gehalten; Weltkarte und Regionskarte zeichnen dasselbe fertige Bild. Die Fahrt hat bis zum Schnitt 0,9 s Zeit dafür, das Entpacken braucht am Gerät grob 30 bis 60 ms. |
| R2 | Graue Regionen werden einmal beim Öffnen der Weltkarte zu einem Bild gerechnet (`ImageRenderer`, im Speicher) und danach nur noch gezeichnet. Ändert sich, was gesperrt ist (Aufreißen), wird neu gerechnet. |
| R3 | Die Wolken bekommen eine feste, vorab gerechnete Unschärfe (zweite Bildfassung im Asset), die Tiefe entsteht über Größe und Deckkraft. |
| R4 | Während der Fahrt zeichnet die Weltkarte eine ruhige Ebene (Bild, graue Regionen, Wege) als `drawingGroup`; Knöpfe und Beschriftungen blenden in den ersten 0,15 s aus und fallen aus dem Baum. |

## 5. Der Übergang selbst (D-572, Karte S58)

### A. Durchflug mit Schärfe (Empfehlung)

- 0,00 s: Region hebt sich, goldener Rand, Stempelklang (wie heute).
- 0,15 s: Kamera fährt, dabei leicht bogenförmig: der Zielpunkt wandert auf einer flachen Kurve zur
  Bildmitte statt auf einer Geraden, die Kamera neigt sich um höchstens 2° und richtet sich am Ende
  auf. Das liest sich wie ein Anflug, nicht wie ein Zoom-Regler.
- ab 0,35 s: **Die gemalte Regionskarte blendet an ihrem Platz in der Weltkarte ein.** Je näher die
  Kamera kommt, desto mehr Regionsbild und desto weniger Weltbild. Das Land wird beim Hineinfliegen
  schärfer statt unschärfer, Orte bleiben am selben Fleck (das ist der Match-Cut, nur durchgehend).
- 0,40 bis 1,0 s: drei Wolkenebenen in verschiedener Tiefe ziehen am Rand vorbei (hinten langsam
  und klein, vorn groß und schnell, vorderste weich). Kein ganz weißes Bild mehr, nur ein kurzer
  heller Schleier von höchstens 35 % am dichtesten Punkt.
- 1,0 s: Ankunft. Die Kamera setzt mit einem kleinen Nachfedern (1 bis 2 % Zoom) auf, die Knoten
  fallen wie heute versetzt ein, die Tafel gleitet herein.
- Heraus: dieselbe Fahrt rückwärts, 1,1 s, Regionsbild blendet vor dem Weltbild aus.
- „Bewegung reduzieren“: wie heute nur eine kurze Überblendung.

### B. Wolkenflug wie heute, nur flüssig

Nur Abschnitt 4. Das Weiß bleibt der Schnitt. Kleinster Aufwand, aber der unscharfe Moment vor dem
Weiß bleibt.

### C. Nahtloser Zoom ohne Wolken

Wie A, aber ganz ohne Wolken und Schleier: klar wie eine Satellitenkarte. Wirkt technischer und
weniger nach Fantasy; die Wolken gehören zur Welt (gesperrte Regionen liegen unter Wolken).

## 6. Architektur

- `WorldFlight` bleibt die reine Rechnung (Zeit → Bild). Neu: `Frame.detail` (Anteil Regionsbild),
  `Frame.haze` (Schleier statt `white`), `Frame.tilt`, Bogenbahn in `Camera.blended`, Nachfedern.
  Alles in Tests prüfbar.
- `MapImageCache` (App/World) hält fertig entpackte Karten; einzige Stelle, die Kartenbilder lädt.
  `CampaignMapView` und `WorldMapView` lesen dort.
- `TransitionProbe` (App/World, nur `#if DEBUG`) misst; im Release fehlt sie ganz.
- Zeiten und Stärken in `WorldStyle` (keine Zahlen im Code).

## 7. Tests

- App: `WorldFlightTests` für Bogen (Ziel liegt bei 0 und 1 genau, dazwischen auf der Kurve),
  Schärfe-Überblendung (0 vor 0,35 s, 1 bei der Ankunft), Schleier ≤ 0,35, Nachfedern endet genau
  auf dem Ziel, Rückweg spiegelt den Hinweg; `MapImageCache` liefert dasselbe Bild zweimal ohne
  neues Laden.
- E2E: `WorldFlightE2ETests` misst hinein und heraus, prüft, dass die Regionskarte am Ziel steht und
  der Rückweg auf der Welt endet; bestehende `WorldE2ETests` bleiben.
- Messung im CI-Bericht, vor/nach im PR.

## 8. Entscheidungen

| Nr. | Inhalt | Stand |
|---|---|---|
| D-570 | Messung der Fahrt (Probe, E2E, Signposts, Bildrate auch auf den Karten) | Vorschlag |
| D-571 | Ruckler beheben: Bild vorab entpacken, graue Regionen einmal rechnen, feste Wolkenunschärfe, ruhige Ebene | Vorschlag |
| D-572 | Art des Übergangs: A, B oder C | Karte S58 |
