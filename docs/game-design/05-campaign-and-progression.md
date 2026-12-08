# 05 – Kampagne und Fortschritt

**Nicht Teil des MVP** (Phase 3). Die Übergabe sah dafür zwei Dateien vor
(Weltkarte, Fortschritt); sie sind hier zusammengelegt, weil beide heute nur
Richtung enthalten und eine Kampagne ohne ihre Belohnungen nicht zu entwerfen ist.

## Kampagnenkarte [ENTSCHIEDEN: Richtung]

Verzweigte Knotenkarte statt offener Welt. Enthält Haupt- und Nebenmissionen,
verborgene Herausforderungen, alternative Routen, Bossmissionen, neue Regionen.
Die Karte soll Entscheidungen erzeugen: welcher Weg, welche Nebenmission, welche
Belohnung.

Beispielregionen (Platzhalter): Flüsterwald, Eisengipfel, Sturmklamm.

### Region 1 und die Vollversion

**[ENTSCHIEDEN D-027]** Steffen, 25.10.2026 (E-4). Zahlen sind Zielgrößen für die erste Rechnung; die Werte kommen in die Missionsdatei.

Herkunft: Übergabe Nr. 10, folgt aus D-015.

D-015 legt das Geschäftsmodell nahe: erste Region kostenlos, Vollversion
einmalig. Daraus folgt eine harte Anforderung an Region 1: **Sie muss allein
überzeugen** und lange genug sein, um ein Urteil zu tragen (Ziel: etwa eine bis
anderthalb Stunden), aber kurz genug, dass man das Ende sieht und mehr will.

#### Region 1 „Flüsterwald" (kostenlos)

```
 M1 ─ M2 ─ M3 ─ M4 ─┬─ M5a Sumpfpfad ─ M6a ─┬─ M7 Boss
                    └─ M5b Ruinen ─── M6b ─┘
            N1 (ab 6 Sternen)      N2 (ab 15 Sternen)
```

| Mission | Neu | Lehrt |
|---|---|---|
| M1 | Wach-, Blitz-, Sporenturm; Plünderer, Flitzer | Grundspiel (heutige Mission 1) |
| M2 | Zwergenbank | Ernten oder verteidigen (spielbar ab 0.16.0) |
| M3 | Aufwerten Stufe 2, Zielwahl | Vertiefen statt verbreitern (spielbar ab 0.18.0, „Pilzhain“) |
| M4 | ~~Festungsfähigkeit~~ (seit R-3 in jeder Mission); Panzerbestie mit Rüstung | Aktiv eingreifen, zähe Ziele (spielbar ab 0.20.0, „Ruinenrand“) |
| M5a/b, M6a/b | Spezialisierungen (je Weg andere zuerst) | Gabelung: Sumpf schickt Flitzer, Ruinen schicken Panzerbestien |
| M7 | Boss „Moorkönig“: Schild und Ruf bei halbem Leben ([02](02-combat-and-towers.md#der-moorkönig-wie-gebaut-p3-4-0280)) | Alles zusammen (spielbar ab 0.28.0, offen nach M6a oder M6b) |
| N1, N2 | Nebenmissionen mit Sonderregel: N1 „Zwei Türme“ (nur Wachturm und Sporenturm, Ort von M1 mit neuem Weg), N2 „Leere Kasse“ (Gegner bringen kein Gold, Pilzhain von M3 mit neuem Weg); erster Sieg bringt ein Banner ([Konzept](../konzepte/p3-5-nebenmissionen.md), D-320 bis D-326) | Wiederspielwert (spielbar ab 0.66.0, keine Veteran-Stufe) |

Beide Wege der Gabelung führen zum Boss. Wer will, spielt den anderen danach
nach. Beide Völker stehen von Anfang an zur Wahl; der Spieler wählt sein Volk
einmal beim Aufbau seines Avatars (D-063, [03](03-races-and-avatar.md#wie-ein-volk-wirkt-phase-3)).

#### Regionen der Vollversion

Region 2 „Eisengipfel" und Region 3 „Sturmklamm", je etwa acht Missionen. Konzept für alle Regionen, Region 2 im Detail und die Weltkarte mit Kamerafahrt: [region-2-und-weltkarte.md](../konzepte/region-2-und-weltkarte.md) (D-340 bis D-354, [VORSCHLAG]). Die Weltkarte selbst ist seit 0.68.0 gebaut ([W-1](../konzepte/w-1-weltkarte.md)). Seit 0.70.0 ist der Eisengipfel betretbar: Mission 2-1 „Passfuß“ mit Serpentine, die übrigen Knoten „in Arbeit“ ([R2-B Teil 1](../konzepte/r2-b-eisengipfel-teil-1.md)). Seit 0.70.1 folgt Mission 2-2 „Krähenschlucht“ mit den ersten Schattenfliegern ([R2-B Teil 2](../konzepte/r2-b-eisengipfel-teil-2.md)), seit 0.70.2 Mission 2-3 „Frostwehr“ mit Schneewehe und Klippe ([R2-B Teil 3](../konzepte/r2-b-eisengipfel-teil-3.md)). Seit 0.71.0 folgt Mission 2-4 „Runentor“ mit dem Schildträger ([R2-C](../konzepte/r2-c-schildtraeger.md)). Jede
bringt **eine** neue Gegnerart (Region 2: Schattenflieger, nur von Wach- und
Blitzturm zu treffen), **einen** neuen Boss und eine neue Kartenoptik. Spätere
Erweiterungsregionen (D-015) dürfen einen volkseigenen Turm oder ein neues Volk
bringen.

#### Sterne und Herausforderungen (E9)

- Sterne nach verbleibendem Leben: 1 (gewonnen), 2 (ab 15), 3 (alle 20). Die
  Grenzen stehen in der Missionsdatei.
- Sterne öffnen Nebenmissionen, nie Hauptmissionen. Niemand bleibt stecken.
- Je Hauptmission eine **Veteran-Stufe** nach dem ersten Sieg (D-148, gebaut 0.63.0): dieselbe
  Karte mit mehr Leben und mehr Gegnern, eigene Sterne, die in die Summe für die Nebenmissionen zählen, nicht in den Rang (D-260, D-261, D-283,
  [Konzept](../konzepte/a-10-veteran-stufe.md)).
- Je Mission ein **Eisern-Modus** nach dem ersten Sieg: eine Einschränkung
  („nur zwei Turmtypen", „Festung hat 1 Leben"). Gibt ein Abzeichen, keinen
  Spielvorteil.

#### Aufwand, nüchtern

Eine Mission ist eine Wegführung, zehn Wellen in der Missionsdatei und eine
Kartenansicht. Wellen und Weg sind Daten; die Karte ist der teure Teil. Deshalb
teilt sich eine Region einen Kartenstil, und die Missionen unterscheiden sich
durch Wegführung, Bauzonen und Wellen. Ein Kartenwerkzeug, das Weg und Zonen
aus einer Datei vorzeichnet, spart hier viel und gehört in Phase 3.

**Verworfen:** fünf Missionen, Rest in der Vollversion; billiger, aber
die freie Region zeigte dann weder Spezialisierungen noch Völker, also genau das
nicht, was Oddlings ausmacht.

## Fortschritt

**[ENTSCHIEDEN D-027]** Steffen, 25.10.2026 (E-4). Zahlen sind Zielgrößen für die erste Rechnung; die Werte kommen in die Missionsdatei.

Leitplanke **[ENTSCHIEDEN]**: Freischaltungen fühlen sich wie Belohnung an, die
Balance hängt nie an Käufen.

Was dauerhaft freigeschaltet wird:

| Freischaltung | Wodurch |
|---|---|
| Türme, Aufwertungen, Spezialisierungen, Festungsfähigkeit | Hauptmissionen ([Region 1](#region-1-und-die-vollversion)) |
| Volk | einmal beim Avatar-Aufbau, beide von Anfang an (D-063) |
| Avatarrang und Talente | Sterne (D-064, D-065, umgesetzt 0.12.0) |
| Ausrüstung mit kleinen Boni | feste Belohnungen aus Missionen und Sternschwellen (D-070, umgesetzt 0.19.0); Schmiede mit Erz hebt sie auf Stufe II und III (R-7b, 0.21.0, D-072) |
| Nebenmissionen | Sterne |
| Bestiarium und Turmbuch (E11): Eintrag mit Bild und Charaktertext | erste Begegnung |
| Banner (Wimpel neben dem Helden auf der Karte) | erster Sieg einer Nebenmission (D-323, D-324, ab 0.66.0) |
| Abzeichen, weitere Banner, Titel für den Avatar | Eisern-Modi, Bosse, alle Sterne einer Region |

Was es **nicht** gibt:
- Keine dauerhaften Werteboni („+5 % Schaden"). Jede Mission rechnet mit
  denselben Werten für jeden Spieler; nur so bleiben die Balancetests gültig.
  **Ausnahme seit D-066 (Steffen, 27.10.2026):** Ausrüstung des Avatars gibt kleine
  Boni. Damit die Balancetests gültig bleiben, rechnen sie künftig jede Mission auch
  mit der stärksten erlaubten Ausrüstung, höchstens +10 % (D-069). Säule 1 wird beim
  ersten Spielen einer Mission geprüft (D-071).

- Keine zweite Währung **[überholt durch D-070: die Schmiede braucht eine Spielwährung, Konzept R-7b]**, keine Erfahrungspunkte, kein Ausdauerbalken. Säule 5.
- Keine täglichen Pflichtaufgaben im ersten Release. Die tägliche Herausforderung
  (E10) bleibt ein Kandidat für nach dem Release und braucht eine Freigabe.

Damit ist Fortschritt: mehr Möglichkeiten, nicht mehr Zahl. Der Spieler wird
besser, nicht sein Spielstand.

## Speicherstand

**[GILT D-022]** Lokal, versioniert, atomar, beim Laden geprüft; Einzelheiten in
[K6](../konzepte/phase-2-3.md#k6--speicherstand). Cloud-Speicher in Phase 4.
Fortsetzen einer laufenden Mission nach Beenden der App: Phase 2.
