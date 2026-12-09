# T-3 Lesbarkeit der Konter (0.82.0)

Teil des Rebalancings [Taktik statt Masse](t-taktik-statt-masse.md), Baustein D (§7).
Seit T-2 (0.81.0) ist jeder Gegner gegen bestimmte Türme stark, schwach oder immun. Wer das
nicht sieht, rät. T-3 macht es sichtbar, ohne Text auf dem Brett und ohne neue Regeln.

## Ziel

Vor der Welle weiß der Spieler, welcher Turm gegen die kommenden Gegner hilft. Am Turm sieht er,
gegen wen der Turm stark ist und gegen wen er nichts ausrichtet. Im Kampf hört und sieht er, ob ein
Treffer sitzt oder abprallt.

## Umfang

| Ort | Was | Entscheidung |
|---|---|---|
| Wellenzettel | Unten rechts am Gegnerbild ein kleines Turmbild: der Turm, der gegen diese Art **stark** ist (höchster Faktor über 1, bei Gleichstand Reihenfolge Wache, Blitz, Sporen). Keiner stark: kein Zeichen | D-451 |
| Tafel am Turm | Unter dem Titel eine Reihe kleiner Gegnerbilder: grün gerahmt „stark gegen“, grau durchgestrichen „wirkungslos gegen“. Nur Gegner der laufenden Mission. Schwach (×0,5) steht nicht da, sonst wird die Reihe zu lang | D-452 |
| Treffer | Starker Treffer: goldene Funken und ein heller, kurzer Treffer. Schwacher Treffer: graue Funken und ein dumpfer Abprall. Gedrosselt je Gegner wie Panzer und Schild | D-453 |
| VoiceOver | Zettel: „8 Plünderer, Blitz stark“. Tafel: „stark gegen Plünderer, wirkungslos gegen Panzerbestie“ | D-451, D-452 |

**Nicht in 0.82.0:** Kampfbilanz je Gegnerart an der Tafel (braucht ein neues Feld am Turm im
Zustand, Regel 4) kommt als 0.82.1. Der Hinweis beim ersten Auftritt „nur wenn man zögert“
bleibt beim bestehenden Zettel mit „!“.

## Architektur

- **Kern (OddlingsCore):** `TowerMatchups` gibt es seit T-1. Neu ist
  `EnemyConfig.strongestCounter(among:)`: der Turm mit dem höchsten Faktor über 1, als reine
  Rechnung aus der Missionsdatei. Keine neue Regel, kein Zustand.
- **Wellenzettel (`WaveForecast`):** `Entry.counter: TowerKind?`, aus `enemies` der Mission.
  Reine Rechnung wie bisher; Knopf und Tests sehen dasselbe.
- **Tafel (`RingMenu.InfoPanel`):** bekommt `TowerMatchups`, gefiltert auf die Gegner der Mission
  (`BalanceConfig.waves`). Größe der Tafel bleibt (`HudLayout.statPanel`): Die Reihe steht in der
  Titelzeile rechts, nicht als neue Zeile.
- **Treffer:** Die Szene übersetzt `GameEvent.matchup(id:strong:)` (seit T-1) in
  `FxDirector.matchup(_:strong:)` und `SoundMoment.strongHit`/`weakHit`. Ton aus dem vorhandenen
  Treffer-Klang mit Tonhöhe (keine neue Datei, D-082). Regel 3: Effekte hängen an Ereignissen.
- **Zähler für Tests:** `fx.stats.strongHits`, `weakHits` (nur Debug, wie `deflects`).

## Sicherheit

Keine Eingabe von außen kommt dazu. Alle Werte kommen aus der beim Laden geprüften Missionsdatei.

## Testplan

- Kern: `strongestCounter` für den Plünderer (Blitz), Gleichstand (Reihenfolge Wache, Blitz, Sporen), Gegner ohne Faktor über 1 (nil, z. B. die Panzerbestie).
- AppTests: Zettel in M1 nennt den Blitz am Plünderer; Tafel des Blitzturms in M4 zeigt die
  Panzerbestie als wirkungslos; Szene zählt starke und schwache Treffer; Text passt (TextFitTests).
- E2E (XCUITest): Zettel trägt „stark“ im Label; Tafel des Turms zeigt `panel.matchups`.
