# T-4: Region 2 taktisch statt Masse (0.88.0)

> Viertes Paket des Rebalancings „Taktik statt Masse“ ([Konzept T](t-taktik-statt-masse.md), §9).
> Region 1 ist seit 0.81.0 bis 0.84.2 umgestellt, Steffen nach Bau 112: „schon cooler“.
> Dieses Paket bringt den Eisengipfel auf dieselben Regeln. Entscheidungen D-520 bis D-529.

## 1. Ziel

Region 2 soll sich anfühlen wie Region 1 seit 0.84.2: wenige, zähe Gegner in Trupps, jeder mit
einem erkennbaren Konter, schneller erster Kontakt, ein Höhepunkt am Ende. Es gelten die
Entscheidungen, die Steffen für das ganze Spiel getroffen hat:

- S50: etwa halb so viele Gegner, nie mehr als 25 gleichzeitig (M7 und Bosse bis 40).
- S51: Konter ×1,5 stark, ×0,5 schwach, ×0 immun.
- S52: Flieger trifft nur die Wachturm-Linie.
- S56: Der Menschenbot gewinnt etwa jedes zweite Mal, mit vollem Helden höchstens 85 %.
- S57: Masse-Bot und Denkprämie gelten ab Mission 4 (Region 2 liegt ganz dahinter).
- Steffen 09.12.: schwer wird es über zähere Gegner, Konter und Gold, nie über mehr Gegner.
  Trotzdem schnell und mit Wucht.

## 2. Befund (Labor, Stufe pr, main 2f1f2c9, 10.12.2026)

| Mission | Gegner je Welle | Vorlauf | Erster Treffer | Menschenbot | Blitz-Anteil (höchster) | Wellenbogen |
|---|---|---|---|---|---|---|
| 2-1 Passfuß | 17 bis 71 | 25 s | 31 s | 42 % | 70 % | Wellen 1–6 kosten so viel wie die Spitze |
| 2-2 Krähenschlucht | 16 bis 81 | 25 s | 38 s | 67 %, voll 83 % | 71 % | Wellen 1–6, 8 wie die Spitze |
| 2-3 Frostwehr | 15 bis 81 | 25 s | 32 s | 42 % | 75 % | Wellen 1–4 wie die Spitze |
| 2-4 Runentor | 15 bis 80 | 25 s | ≤ 30 s | im Band | 71 % | Wellen 2, 4, 6, 8 wie die Spitze |
| 2-5a Gletscherweg | 16 bis 82 | 25 s | ≤ 30 s | 33 % | 58 % | ok, eine Schwerpunktinsel |
| 2-5b Tiefenhalle | 16 bis 82 | 25 s | 36 s | im Band | 55 % | ok |
| 2-6a Eisbruch | 16 bis 82 | 25 s | 36 s | 42 %, voll 75 % | 71 % | Wellen 1, 2, 4 wie die Spitze |

Dazu:
- **Keine Konterwerte.** In allen `mission-2-*.json` fehlt `towerFactors`; die Matrix aus Konzept T
  gilt dort noch nicht. Der Wellenzettel zeigt deshalb in Region 2 keinen starken Turm.
- **Masse wird nicht gemessen.** `labor.json` nennt `crowdLimit` nur für Region 1. Mit bis zu 82
  Gegnern je Welle liegt Region 2 sicher über 25 gleichzeitig.
- **Blitz trägt 55 bis 75 % des Schadens.** Der Grund ist die Masse: Ketten lohnen gegen lange
  Reihen, und in Region 2 fehlen die Gegner, gegen die Blitz nichts ausrichtet.
- Plünderer haben in Region 2 noch 70 Leben (Region 1 seit T-2: 180), weil die Zahl nie halbiert wurde.

## 3. Umfang

**Drin:** `mission-2-1` bis `mission-2-6a` (Wellen, Konter, Vorlauf, Gold), `labor.json`
(Messung für Region 2), Tests, Doku.
**2-6b „Schmiedeherz“** (PR #173, Region-2-Thread) kommt dazu, sobald er auf main ist. Bis dahin
fasse ich die Datei nicht an.
**Nicht drin:** 2-7 „Gletschertor“ mit dem Frostwyrm (0.85.x). Der Region-2-Thread baut sie
schon nach diesen Regeln (≤ 25 gleichzeitig, erster Treffer ≤ 30 s, Flieger nur Wachturm-Linie)
und stimmt die Werte vor dem Festlegen mit diesem Thread ab.
**Keine Regel im Kern ändert sich.** Konter, Schild, Lawine, Stollen und Flieger sind gebaut;
T-4 setzt nur Zahlen. Turmwerte bleiben (Steffen 09.12.).

## 4. Konter in Region 2 (D-520)

Die Matrix aus [Konzept T §5](t-taktik-statt-masse.md) gilt unverändert, eingetragen wie in
Region 1 (`mission-07.json` als Vorlage):

| Gegner | Wache | Blitz | Sporen |
|---|---|---|---|
| Plünderer | 0,5 | 1,5 | 1 |
| Flitzer | 1,5 | 0,5 | 1 |
| Panzerbestie | 1 | 0 | 1 |
| Moorhexe | 1,5 | 1,5 | 1 |
| Pilzbalg | 1 | 1 | 0 |
| Sporling | 0 | 1,5 | 1,5 |
| Schattenflieger | 1,5 | (trifft nicht, D-442) | (trifft nicht) |
| Schildträger | 1 (Schild vorn bleibt) | 1,5 | 1 |

`needsTwoAnswers` prüft beim Laden, dass jeder Bodengegner zwei Türme hat, die ihn treffen.

## 5. Masse halbieren, Gegner zäher (D-521)

Wie T-2 in Region 1 (§9a Konzept T): je Welle etwa die Hälfte der Gegner in dichten Trupps,
dafür mehr Leben, sodass die Wellenstärke (Summe Leben × Konter der erwarteten Bauweise) etwa
gleich bleibt. Ziel: höchstens **25 gleichzeitig** in jeder Region-2-Mission. Im Labor wird das
für die Knoten 2-1 bis 2-6a in `crowdLimit` eingetragen und ist damit rot (`crowdIsRed`).

**Blitz-Anteil** sinkt über die Mischung, nicht über den Turm: weniger lange Plünderer-Reihen,
dafür Panzerbestien (immun gegen Blitz) und Flitzer (schwach gegen Blitz) in den Wellen, in
denen der Blitz heute über 55 % liegt. Schildträger bleiben das Ziel des Blitzes (springt hinter
den Schild); dafür steht vor ihnen ein Flitzer-Trupp, der die Wache verlangt.

## 6. Tempo (D-522)

- Vorlauf vor Welle 1: 20 s statt 25 s, wie in Region 1 seit 0.84.2.
- Erster Treffer höchstens 30 s. Wo der Weg lang ist (2-2, 2-5b, 2-6a), läuft die erste Gruppe
  früher los oder schneller (Flitzer vorn), nicht mit mehr Gegnern.
- Zähe Gegner bekommen die Wucht aus 0.84.2 von selbst (`BalanceConfig.toughness`).

## 7. Wellenbogen (D-523)

Die frühen Wellen kosten heute so viele Leben wie die Spitze, weil Masse früh durchrutscht.
Mit halbierter Masse und Kontern sollen Wellen 1 bis 3 lehren (ein Gegnertyp, ein Konter) und
der Höhepunkt am Ende liegen. Das Labor prüft das schon (`difficultyCurve`); die Warnungen
für Region 2 müssen verschwinden.

## 8. Ziele im Labor (D-524)

- `crowdLimit`: 2-1 bis 2-6a je 25 (2-6b und 2-7 tragen ihre Threads ein).
- `massMustLose` und `thinkingPremium` (0,25): 2-1 bis 2-6a (nach S57 gilt beides ab M4).
- `earlyReserveMax` und `randomWinMax` wie Region 1 ab M4 (1,5 bzw. 0,2).
- `humanWinRate` bleibt wie heute für Region 2; das Band aus S56 hält.
- Tempo und erster Treffer gelten schon für alle Knoten.

## 9. Architektur und Sicherheit

Nur Daten (`mission-2-*.json`, `labor.json`). Die Missionen laufen beim Laden durch dieselbe
Prüfung wie bisher (`BalanceConfig.validate`, `needsTwoAnswers`). Keine neue Datei von außen,
kein Code im Kern. Werkzeug zum Ändern: `wave.py` (behält das Format).

## 10. Testplan

- Kern: `MissionTwo*Tests` (je Mission: jede gute Mischung gewinnt ohne Rang, Monokultur
  verliert), `BalanceTests`, `TacticsLabTests` mit neuem Test: Region 2 hält 25 gleichzeitig,
  Konter in jeder Region-2-Mission gesetzt (rot gesehen vor dem Eintragen).
- Labor voll (`--stufe pr`): keine rote Zeile, Warnungen für Region 2 nur noch dort, wo sie bis
  zum Spieltest stehen dürfen (Menschenbot-Band).
- App: Tests mit festen Gegnerzahlen in Region 2 (Wellenzettel, BuildAids) anpassen.
- E2E: Region-2-Tests (Lawine, Flieger, Schild) laufen unverändert durch.

## 11. Ablauf

1. Konzept (dieser PR, Entwurf).
2. Nach Merge von #173: Konter und Masse für 2-1 bis 2-6a, dann 2-6b.
3. Labor nachziehen, Kerntests, CI, Merge, Bau.

## 12. Entscheidungen

| Nr. | Inhalt | Stand |
|---|---|---|
| D-520 | Konter-Matrix aus Konzept T gilt unverändert in Region 2 | folgt aus S51/S52 |
| D-521 | Region 2: halbe Masse in Trupps, ≤ 25 gleichzeitig, Blitz über die Mischung begrenzen | folgt aus S50 |
| D-522 | Vorlauf 20 s, erster Treffer ≤ 30 s über frühere oder schnellere erste Gruppe | folgt aus Steffen 09.12. |
| D-523 | Frühe Wellen lehren, Höhepunkt am Ende | folgt aus D-146 |
| D-524 | Labor misst Region 2 wie Region 1 ab M4 | folgt aus S57 |
