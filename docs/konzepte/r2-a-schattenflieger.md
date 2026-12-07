# Konzept R2-A: Schattenflieger

Status: Rolle **[ENTSCHIEDEN]** im Region-2-Konzept (Abschnitt 2.3, Karte S49 Reihenfolge), Umsetzung
D-360 bis D-366 [gilt] · Stand 07.12.2026 · Version 0.69.0 · Grundlage:
[Region 2 und Weltkarte](region-2-und-weltkarte.md), Abschnitte 2.3 und 4.3.

## Ziel

Der erste Gegner, der nicht auf dem Weg läuft. Der Schattenflieger zieht auf einer eigenen, kürzeren
Linie über die Karte. Nicht jeder Turm erreicht ihn: Wachturm und Blitzturm ja, der Sporenturm nicht.
Damit fragt Region 2 als erstes: Hast du Luftabwehr an der Fluglinie?

R2-A baut die Regel, die Prüfung, das Labor und die Darstellung. Eingesetzt wird der Flieger ab
Mission 2-2 (R2-B); bis dahin steht er in keiner Mission von Region 1.

## Umfang

- Kern: Fluglinien in der Karte, Gegner mit `flying`, Türme mit `hitsAir`, Ausnahmen für Sporen,
  Fähigkeit, Mauer und Furt; Prüfung beim Laden.
- Labor: Bauweise ohne Luftabwehr verliert gegen eine Probe mit Fliegern, eine mit Luftabwehr gewinnt.
- App: Flieger schwebt über allem mit Schatten am Boden, eigene Figur, Name und Ton.
- Nicht: Klippe (Reichweite gegen Flieger), Schneewehe, Region-2-Missionen (R2-B).

## Regeln

| Nr. | Regel | Warum |
|---|---|---|
| D-360 | **Fluglinien** stehen in `map.airPaths`. Sie zählen hinter den Bodenwegen weiter: Bei einem Bodenweg ist die erste Fluglinie Weg 1. Eine Gruppe nennt sie wie jeden Weg mit `path`. Fluglinien enden an der Festung wie Wege, blockieren aber keinen Bauplatz. | Ein Gegner hat genau einen Weg (D-245); Position, Fortschritt und Durchbruch bleiben eine Rechnung. Unter der Fluglinie zu bauen ist die Antwort, nicht verboten. |
| D-361 | **Flieger** sind Gegner mit `flying: true`. Sie dürfen nur auf Fluglinien kommen, Bodengegner nur auf Wegen. Flieger zerfallen nicht, rufen nicht und sind kein Boss (der Frostwyrm kommt mit eigenen Phasen in R2-E). | Ein Sporling auf einer Fluglinie wäre ein Bodengegner in der Luft. |
| D-362 | **Treffbarkeit**: Ein Turm trifft Flieger nur mit `hitsAir: true` in seinen Werten. Fehlt es, trifft er sie nie. Aufwertung und Spezialisierung erben es. Eine Mission mit Fliegern braucht mindestens einen Turm, der sie trifft. | Region 1 bleibt unverändert, ihre Prüfsummen auch. Wert in der Datei, nicht im Code. |
| D-363 | **Was Flieger nicht trifft**: Sporenpuls (kein Schaden, keine Verlangsamung, keine Fäulnis), Steinregen und Mondmal (schlagen am Boden ein), Mauer des Bollwerks, Furt. Der Heiler heilt Flieger in seinem Umkreis mit. | Konzept 2.3. Heilen ist kein Einschlag, sondern Nähe. |
| D-364 | **Kettenblitz** springt zwischen Luft und Boden. | Konzept 2.3: das ist die Kombination, die man suchen soll. |
| D-365 | **Abdeckung** für Bot und Hand zählt Fluglinien nach ihrem Gegneranteil mit, aber nur für Türme, die Flieger treffen. | Sonst stellt der Bot Sporentürme unter die Fluglinie. |
| D-366 | **Darstellung**: Der Flieger schwebt über Türmen und Wolken der Figuren, sein Schatten liegt auf dem Boden unter ihm und zeigt, wo er ist. Er bekommt bis zur 3D-Figur (wie der Sporling in 0.42.0) ein gemaltes Bild mit Flügelschlag in der Szene. | Lesbarkeit (E3), Figuren-Pipeline braucht TRELLIS-Kontingent. |

## Architektur

- `MapConfig.airPaths: [[Point]]?`, `allPaths` = Wege, dann Fluglinien. `MissionMap` kennt
  `groundRouteCount`; Abstand zum Weg, Bauplatz, Einrasten der Fähigkeit und Mauer nur gegen Bodenwege.
- `EnemyConfig.flying: Bool?`, `TowerConfig.hitsAir: Bool?`.
- `Simulation`: eine Stelle `canHit(_ enemy:, hitsAir:)` für Zielwahl, Salve und Kette; `enemiesInRange(…, includesFlying:)` für Sporen und Fähigkeit; `move` ohne Furt und Mauer für
  Flieger. Keine neue Schrittfolge, keine Tabelle.
- `ConfigValidation`: `flyerOnGround`, `walkerInAir`, `noAirDefense`, `flyerCannotSplitOrLead`,
  Fluglinie zu kurz, nicht endlich, endet nicht an der Festung, unbenutzt (wie Wege).
- Labor: Probe in `FlyerTests` (eigene Karte): sechs Sporentürme verlieren gegen fünf Flieger, sechs
  Wachtürme mit `hitsAir` gewinnen, und der Bot stellt sie selbst in Reichweite der Fluglinie.
- App: `EnemyNode.lift` hebt Figur, Lebensleiste und Effekte um `BattleStyle.flyAltitude`, der Schatten
  bleibt am Boden (blasser, schmaler, `FxStyle.flyShadow*`); `aimPoint` ist das Ziel der Schützen. Flieger
  liegen eine Tiefe über allen Läufern. Kein Staub (`dustSize` 0).

## Sicherheit

Neue Felder sind optional und werden beim Laden geprüft wie alle Wegdaten; ein Fehler hält den Start
an. Keine neuen Rechte, kein Netz.

## Tests

- Kern `FlyerTests`: Fluglinie verlängert keine Bausperre; Sporen, Steinregen, Mondmal, Mauer, Furt
  wirken nicht; Wachturm ohne `hitsAir` schießt vorbei, mit trifft; Kette springt von Boden in Luft;
  Durchbruch kostet Leben; Prüfregeln je einmal rot; Region-1-Prüfsummen unverändert.
- Labor: ohne Luftabwehr verliert, mit gewinnt.
- App: Flieger liegt über Türmen, Schatten am Boden; Name und Ton; Bild im Atlas mit Herkunft.

## Nicht drin

Klippe und Schneewehe (R2-B), Missionen von Region 2 (R2-B ff.), Frostwyrm (R2-E), 3D-Flugfigur
(folgt, sobald TRELLIS frei ist).
