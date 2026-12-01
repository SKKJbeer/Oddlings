# Konzept: Gelände, Wellenbogen und Labor fürs Leveldesign (A-6, Rest)

Stand 30.11.2026 · Version 0.57.0 · Kennzeichnung nach [CLAUDE.md](../../CLAUDE.md#kennzeichnung)
Grundlage: [Leveldesign](aaa-leveldesign.md) (Grundsätze, Gelände, Wellendramaturgie,
Labor), [AAA-Review](aaa-review.md) Plan A-6, D-141 (Bauinseln), D-142 (Vertikalschnitt),
D-073 (Labor), [Review 2](aaa-review-2-gesamtstand.md) (S38: Gelände und mehrere Wege
folgen nach dem Bildstand). Entscheidungen dieses Pakets: D-230 bis D-236.

## Was von A-6 schon steht

| Teil | Stand |
|---|---|
| Bauinseln je Karte | alle neun Missionen (A-4, R2-2, 0.38.0 bis 0.54.0) |
| Neue Gegnerrollen | Moorhexe ab M6a, Pilzbalg ab M6b, M7 gemischt (0.42.0, [Konzept](a-6-heiler-und-teiler.md)) |
| **Gelände mit Regel** | fehlt: Anhöhe (ab M4), Furt (ab M5a) |
| **Wellenbogen** | fehlt: Wellen haben keine Rolle, niemand prüft, wo die Spitze liegt |
| **Labor misst Leveldesign** | fehlt: Lösungsvielfalt, Inselnutzung, Spitze |

Mehrere Wege (zweiter Eingang, Kreuzung) sind ein eigenes Paket (A-9, D-147), die
Wellenzahl je Mission (8 bis 15) und das Nachschärfen der Wellen gehören zu A-8 (D-146):
erst messen, dann die Wellen danach ausrichten.

## Ziel

1. **Der Ort trägt eine Regel.** Zwei Geländearten, beide sichtbar, beide aus Daten:
   die **Anhöhe** (ein Turm darauf sieht weiter) und die **Furt** (Gegner im Wasser sind
   langsamer und leiten den Blitz weiter). Damit bekommen M4 und M5a ihre Neuheit am Ort,
   und die Furt bietet eine Synergie, die nicht der Spieler baut, sondern die Karte anbietet
   (Säule 1, Sporenfunke als Ortsfassung).
2. **Wellen haben eine Rolle.** Einführung, Probe, Atempause, Spitze, Finale stehen in der
   Missionsdatei. Der Wellenzettel zeigt die Spitze an, damit man sich darauf einstellen
   kann (Säule 3: planbar).
3. **Das Labor misst Leveldesign**, bevor ein Spieler es merkt: wie viele Inseln in Siegen
   genutzt werden, ob mehr als ein Schwerpunkt gewinnt, ob die Spitze wirklich die
   gefährlichste Welle vor dem Finale ist.

## Umfang und Schnitt mit A-7

**A-6 (0.57.0)** bringt Regeln, Datenfelder, Prüfung beim Laden, Anzeige auf der Tafel,
Wellenrollen in allen neun Missionen und die Labor-Kennzahlen. **Keine Mission bekommt in
0.57.0 schon Gelände**: Eine Regel, die man auf der Karte nicht sieht, verstößt gegen
Grundsatz 5 („Ort trägt die Regel“). Gelände kommt mit seinem Bild in A-7 (0.58.0):
Anhöhe in M4 und M7, Furt in M5a und M7, je zuerst durchs Labor, dann ins Diorama (Regel
aus A-4). **D-235.**

## Regeln

### Anhöhe (D-231) [VORSCHLAG, Karte S39]

- Eine Bauinsel der neuen Art `height` ist eine Anhöhe (altes Turmfundament, Felskuppe).
  Sie ist klein (1 bis 2 Felder, geprüft beim Laden).
- Ein Turm auf einer Anhöhe hat Reichweite × `terrain.height.rangeFactor` (Vorschlag 1,2).
  Gilt für Wach-, Blitz- und Sporenturm auf jeder Stufe und Spezialisierung, nicht für die
  Bank (sie hat keine Reichweite).
- **Eine Stelle rechnet das:** `Simulation.stats(of: Tower)` legt den Faktor auf
  `BalanceConfig.stats(of:)`. Simulation, Zielwahl fürs Bild (`aim`), Bot, Reichweitenkreis
  und Wertetafel fragen dort. Für die Vorschau vor dem Bau gibt es
  `Simulation.stats(of: kind, level:, at: cell)`.
- Die Tafel zeigt die Reichweite mit Faktor und darunter den Grund („Anhöhe: +20 %
  Reichweite“), damit die Wirkung keine unsichtbare Zahl ist (UI-02).

### Furt (D-232) [VORSCHLAG, Karte S39]

- `map.fords`: Rechtecke in Feldern. Ein Gegner, dessen Position (Punkt auf dem Weg) in
  einer Furt liegt, ist **nass**.
- Nasse Gegner laufen mit Tempo × `terrain.ford.speedFactor` (Vorschlag 0,85). Der Faktor
  multipliziert sich mit der Verlangsamung der Sporen; die Sporenregel „kein Stapeln“ gilt
  zwischen Sporentürmen, nicht zwischen Turm und Gelände. Unter einem gehobenen Schild
  oder betäubt steht der Gegner ohnehin.
- **Blitz springt weiter:** Liegt der Gegner, von dem ein Sprung ausgeht, in einer Furt, ist
  der Sprungradius × `terrain.ford.chainRadiusFactor` (Vorschlag 1,3). Gemessen wird wie
  bisher vom zuletzt getroffenen Gegner aus.
- Keine neue Zahl im Zustand: Nass ist eine Frage an Position und Karte, jederzeit gleich
  beantwortet. Der Spielstand bleibt gültig.

### Prüfung beim Laden

- `height`-Inseln nur mit `terrain.height`, höchstens `terrain.height.maxCells` Felder.
- Furten nur mit `terrain.ford`; jede Furt liegt in der Karte und berührt den Weg (sonst
  wirkt sie nie).
- Faktoren endlich und größer 0; `speedFactor` höchstens 1, `rangeFactor` und
  `chainRadiusFactor` mindestens 1. Gelände macht nie schwächer, was darauf steht.
- `terrain` ohne Anhöhe und ohne Furt in der Karte ist ein Fehler (tote Werte).

## Wellenbogen (D-233)

`WaveConfig.role`: `intro`, `probe`, `breather`, `peak`, `finale`. Nur Beschreibung und
Prüfung, keine Regel. Prüfung beim Laden, wenn eine Welle eine Rolle hat, dann alle:

- erste Welle `intro`, letzte `finale`, genau eine `peak`, und sie steht vor dem Finale;
- `intro` und `finale` nur an ihrer Stelle.

Die Rollen in Region 1 ergeben sich aus den heutigen Wellen: Einführung Welle 1; Atempause,
wo die Bedrohung (Leben × Anzahl × Wellenfaktor) unter der vorigen Welle liegt; Spitze die
stärkste Welle vor dem Finale; sonst Probe. Liegt die gemessene Gefahr woanders, meldet es
das Labor; die Wellen selbst richtet A-8 aus.

**Wellenzettel (D-236):** Ist die nächste Welle die Spitze oder das Finale, trägt der Zettel
einen roten Rand, und VoiceOver liest „Spitze“ bzw. „Finale“. Kein neuer Text auf dem Zettel,
seine Größe bleibt (HudLayout meidet genau dieses Rechteck).

## Labor-Kennzahlen (D-234)

Neu je Lauf: Gold je Insel (`zoneGold`, über die Inselkennung) und verlorene Leben je Welle
(`livesLostByWave`). Neu je Mission, aus gewonnenen Läufen von Zufalls- und Menschenbot:

| Kennzahl | Was | Ziel [HYPOTHESE] | Stufe |
|---|---|---|---|
| **Inselnutzung** | Anteil der Inseln, die in mindestens einem Sieg bebaut sind | ≥ 60 % (`targets.zoneUse`) | Warnung |
| **Lösungsvielfalt** | verschiedene Inseln, die in einem Sieg das meiste Gold tragen (bis 0.58.0: mindestens ein Drittel, siehe [A-8](a-8-schwierigkeit-und-wellenbogen.md)) | ≥ 2 (`targets.focusZones`) | Warnung |
| **Spitze** | keine Welle vor der Spitze kostet in Menschenläufen mehr Leben als sie | ja | Warnung |

Warnung, nicht rot: Die Ziele sind Hypothesen bis zum Spieltest (wie die Siegquote des
Menschenbots). Werte in `labor.json`, keine Zahl im Code. Der Bericht schreibt die
Kennzahlen je Mission, die Warnungen stehen in der CI-Ausgabe.

## Architektur

| Teil | Wo | Wer darf was |
|---|---|---|
| `TerrainConfig` (`height.rangeFactor`, `height.maxCells`, `ford.speedFactor`, `ford.chainRadiusFactor`) | `BalanceConfig.terrain`, Missionsdatei | nur lesen |
| `BuildZone.Kind.height`, `MapConfig.fords` | Missionsdatei `map` | nur lesen |
| `MissionMap.isFord(_:)`, `rangeFactor` je Zelle | `MissionMap` (Feld je Zelle, keine Tabelle) | rein |
| `Simulation.stats(of:)`, `stats(of:level:at:)` | einzige Stelle mit Geländefaktor | rein |
| Tempo in der Furt, Sprungradius | `Simulation.move`, `chainTargets` | Simulation |
| `WaveConfig.role` | Missionsdatei, `ConfigValidation` | nur lesen |
| Kennzahlen | `OddlingsLab` (`BotRun`, `Lab.evaluate`) | nur messen |
| Tafel, Kreis, Zettel | `BattleController`, `BattleHUD` | zeigt, ändert nie Zustand |

Architekturregeln: Gelände nur aus der Datei, keine Iteration über Tabellen (Furt und
Inselart als Felder je Zelle), Ereignisse unverändert. Fehlt `terrain`, rechnet alles wie
bis 0.56.0; die Prüfsummen der Missionen ohne Gelände bleiben gleich.

## Sicherheit

Neue Felder der Missionsdatei laufen durch `ConfigValidation` (Bereiche, Lage in der Karte),
bevor sie die Simulation erreichen. Keine neue Eingabe von außen, kein Netz.

## Tests

| Ebene | Test |
|---|---|
| Simulation | `TerrainTests`: Anhöhe hebt die Reichweite und trifft dadurch einen Gegner, den derselbe Turm ohne Anhöhe nicht trifft; Bank unberührt; Furt bremst (Strecke nach n Takten), multipliziert mit Sporen; Blitz springt aus der Furt weiter, außerhalb nicht; Prüfung weist kaputte Werte ab (je Regel ein Fall); Determinismus mit Gelände |
| Wellen | `WaveRoleTests`: alle Missionen haben Rollen, erste Einführung, letzte Finale, genau eine Spitze; Prüfung weist zwei Spitzen, fehlendes Finale und halbe Rollen ab |
| Labor | `LabTests`: Gold je Insel addiert sich zum ausgegebenen Gold, Leben je Welle zu den verlorenen; Kennzahlen erzeugen Warnungen, nie rot |
| App | Tafel zeigt den Anhöhe-Grund und die größere Reichweite (`TowerStatsTests`); Zettel markiert Spitze und Finale (`BuildAidsTests`) |
| E2E | Wellenzettel in Mission 1 bleibt bedienbar und liest die Rolle vor (`GuideE2ETests`) |

## Entscheidungen

| Nr. | Frage | Empfehlung | Stand |
|---|---|---|---|
| D-230 | Gelände mit Regel in Region 1 | Anhöhe und Furt (Karte S39) | wartet auf Steffen, gebaut wird die Empfehlung |
| D-231 | Anhöhe als Inselart, Faktor auf der Reichweite an einer Stelle | `height` + `Simulation.stats(of:)` | Claude, Architektur |
| D-232 | Furt als Rechtecke, Tempo und Sprungradius | `map.fords`, Faktoren in `terrain.ford` | Claude, folgt aus D-230 |
| D-233 | Wellenrollen in der Missionsdatei | gilt, nur Beschreibung und Prüfung | Claude, umkehrbar |
| D-234 | Labor-Kennzahlen Leveldesign als Warnung | gilt bis zum Spieltest | Claude, Werkzeug |
| D-235 | Gelände erst mit seinem Bild (A-7) | 0.57.0 Regeln, 0.58.0 Orte | Claude, Reihenfolge |
| D-236 | Spitze und Finale am Wellenzettel | roter Rand, VoiceOver-Wort | Claude, umkehrbar |

## Risiken

- **Furt plus Sporen** kann zu stark bremsen. Das Labor misst es mit den Missionen in A-7;
  Faktoren stehen in der Datei.
- **Labor-Laufzeit** steigt nicht: Die Kennzahlen werten vorhandene Läufe aus.
- **Spitze nicht dort, wo die Rolle steht**: Dann meldet das Labor eine Warnung, und A-8
  richtet die Wellen aus. Bewusst kein Rot, solange Wellen und Bots Annahmen sind.
