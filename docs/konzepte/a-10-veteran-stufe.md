# A-10: Veteran-Stufe je Mission (0.63.0)

Stand 02.12.2026 · D-260 bis D-263 · Paket A-10 des [AAA-Schnitts](aaa-review.md) · Entscheidung D-148
(Steffen, 16.11.2026, Karte S32): „Veteran-Stufe je Mission nach dem ersten Sieg, mehr
Gegner, eigene Sterne; Eisern bleibt dazu“ · [Gesamtbild, Abschnitt 5](gamedesign-gesamtbild.md#5-wiederspielwert)
· Marktanalyse E9 („dieselbe Karte, neue Frage“).

## Ziel

Wer eine Mission gewonnen hat, soll einen Grund haben, sie noch einmal zu spielen, ohne
dass die Kampagne für Erstspieler schwerer wird. Die Veteran-Stufe ist dieselbe Karte mit
mehr Druck. Sie fordert, was Rang, Talente, Ausrüstung und Spezialisierungen dem Spieler
inzwischen geben, und belohnt mit eigenen Sternen.

## Umfang

- Je Hauptmission (M1 bis M7) eine Veteran-Stufe, offen nach dem ersten Sieg dieser Mission.
- Wahl auf der Missionstafel: „Normal“ und „Veteran“, sichtbar erst nach dem Sieg auf
  Normal (D-263). Voreinstellung bleibt „Normal“.
- Eigene Sterne je Mission auf der Veteran-Stufe (dieselben Schwellen: 1, ab 15 Leben 2,
  bei 20 Leben 3).
- Balance: Jede Veteran-Stufe ist mit Rang und Ausrüstung nach drei Sternen in dieser
  Mission knapp zu gewinnen; Monokulturen verlieren auch hier.

Nicht drin: Eisern (bleibt eigenes Paket, D-148), Nebenmissionen N1/N2 (eigenes Paket
P3-5), neue Gegner, neue Karten, eine freie Stufenwahl vor dem ersten Sieg (D-148).

## Architektur

**Daten.** Jede Missionsdatei bekommt einen optionalen Block `veteran`. Fehlt er, gibt es
für die Mission keine Veteran-Stufe. Inhalt nach Entscheidung S44 (unten), wie gebaut
die Empfehlung, zum Beispiel Mission 7:

```json
"veteran": { "hpScale": 1.07, "countScale": 1.1, "startGold": 1 }
```

Die Faktoren wirken beim Laden: `BalanceConfig.veteranStage()` liefert eine zweite, gültige
Konfiguration (Wellen mit hpScale × Faktor, Gruppen mit kaufmännisch gerundeter Anzahl,
ein Boss bleibt einer, Startgold × Faktor). Die Simulation kennt keine Stufe; sie bekommt eine fertige Konfiguration. So
bleiben Regeln, Prüfsumme und Fortsetzen unverändert (Architekturregeln 1, 4, 7).

**Fortschritt.** `MissionRecord` bekommt `veteranStars` (optional, fehlt = 0). Spielstand
Schema 4 mit Migration 3 → 4 ohne Inhalt, damit eine ältere App den neuen Stand nicht
liest und nicht überschreibt. Veteran-Sterne zählen in die
Summe, die Nebenmissionen öffnet (`unlockStars`, Karte S45, Nachtrag 0.64.1), nicht in den Rang.

**Fortsetzen.** `SuspendedBattle` trägt die Stufe mit; der Fingerabdruck der Konfiguration
nimmt die Veteran-Konfiguration, so dass ein Stand nie mit der falschen Stufe weiterläuft.

**Oberfläche.** Die Missionstafel zeigt nach dem Sieg zwei Knöpfe, Normal und Veteran;
die Sterne oben folgen der Wahl. `AppFlow.stage` hält die Stufe, `start(_:stage:)` setzt
sie, „Weiter“ im Menü startet Normal. Ein Abzeichen im Kampf folgt, wenn Steffen es am
Gerät vermisst.

**Prüfung.** `VeteranBalanceTests` (Simulation, läuft in der CI unter Linux): je Mission
hat die beste Mischung des schwächeren Volks mit Rang und Ausrüstung nach drei Sternen
eine Reserve im Band 1,0 bis 1,2, die Völker liegen höchstens 0,45 auseinander (D-262),
keine Monokultur gewinnt. Ins Balance-Labor kommt die Stufe, wenn Steffen sie am Gerät
bestätigt hat.

**Ergebnis der Abstimmung** steht in [04](../game-design/04-economy-and-balance.md#veteran-stufe-a-10-0630-hypothese).

## Bedienentscheidungen

| Frage | Empfehlung | Entschieden |
|---|---|---|
| S44 Wie die Veteran-Stufe schwerer wird | Faktoren je Mission (Leben, Anzahl, Startgold), abgestimmt | Steffen, Karte S44 (D-260) |
| S45 Was Veteran-Sterne bringen | Eigene Sterne, eigener Zähler; öffnen nichts (Abzeichen je Region kommt mit den Abzeichen aus 05) | Steffen, Karte S45: zählen für die Nebenmissionen mit (D-261, D-283, 0.64.1) |
| Wahl auf der Missionstafel | zwei Knöpfe nach dem Sieg, Voreinstellung Normal | Claude, umkehrbar (D-263) |

## Sicherheit

Der Block `veteran` kommt aus der gebündelten Konfiguration und wird beim Laden geprüft
(Faktoren größer gleich 1 für Leben und Anzahl, Startgold in (0, 1]). Der
Spielstand prüft `veteranStars` auf 0 bis 3 und verwirft eine Veteran-Fortsetzung, wenn
die Mission keine Veteran-Stufe hat.

## Testplan

- Kern: Veteran-Konfiguration aus den Faktoren (Leben, Anzahl, Gold), Prüfung ungültiger
  Faktoren, Fortschritt mit Veteran-Sternen, alter Spielstand lädt, Fortsetzen trägt die
  Stufe, Sperre vor dem ersten Sieg.
- Balance: `VeteranBalanceTests` (siehe oben).
- App: Stufe gesperrt vor dem Sieg, prägt die Mission, eigene Sterne, Erz wie ein
  wiederholter Sieg, Fortsetzen auf der Stufe; Tafel passt mit der Wahl aufs iPhone SE;
  E2E wählt in M1 Veteran und startet.
