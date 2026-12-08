# Konzept R2-B Teil 2: Mission 2-2 „Krähenschlucht“ mit den ersten Schattenfliegern

Status: Mission, Gegner und Reihenfolge **[ENTSCHIEDEN]** im Region-2-Konzept (Karten S46 bis S49),
Umsetzung D-375 bis D-381 [gilt] · Stand 07.12.2026 · Version 0.70.1 · Grundlage:
[Region 2 und Weltkarte](region-2-und-weltkarte.md) (2.2, 2.3, 2.5), [R2-A Schattenflieger](r2-a-schattenflieger.md),
[Teil 1](r2-b-eisengipfel-teil-1.md).

## Ziel

Seit 0.69.0 kann die Simulation Flieger, aber keine Mission schickt einen. In 2-2 lernt der Spieler den
Schattenflieger kennen: Der Boden-Weg windet sich um eine Schlucht und quert sie auf einer Seilbrücke,
die Flieger nehmen die kurze Linie quer über die Schlucht. Wer nur Sporen baut oder nur am Weg, lässt
sie durch. Wer Wach- und Blitztürme an die Stellen stellt, wo Flug- und Bodenlinie sich kreuzen, trifft
beide.

## Umfang

- Mission 2-2 mit Bodenweg, Fluglinie, Bauinseln, zehn Wellen, Labor-Zielwerten.
- Knoten 2-2 in `region-02.json` bekommt Mission und Neuheit `flyers` („Neu: Schattenflieger“).
- Diorama `map_mission22_ground` mit Schlucht und Seilbrücke (Winter-Bausatz aus Teil 1).
- E2E-Test: Ein Schattenflieger erscheint in 2-2 auf seiner Fluglinie, schwebt über dem Boden und wird
  von einem Wachturm getroffen.
- Nicht: Schneewehe und Klippe (Teil 3), 3D-Figur des Fliegers (eigenes Paket, D-366).

## Regeln

| Nr. | Regel | Warum |
|---|---|---|
| D-375 | **Bodenweg um die Schlucht**: Er kommt oben links herein, läuft an der Westkante hinab, quert die Schlucht unten auf der Seilbrücke, steigt an der Ostkante wieder hinauf und biegt über den Oberhang zum Tor rechts. Zwei lange senkrechte Stücke wie in 2-1 (Serpentine wird geprüft). | Konzept 2.2: 2-2 prüft die Serpentine aus 2-1. |
| D-376 | **Fluglinie quer über die Schlucht**: von der Felskante links in einer geraden Linie zum Tor. Sie kreuzt den Bodenweg dreimal (Westkante, Ostkante, Oberhang). An jeder Kreuzung liegt eine Bauinsel. | Konzept 2.3: Die Antwort ist der Turm an der Kreuzung, wo Blitz von Luft auf Boden springt. |
| D-377 | **Keine Bauinsel in der Schlucht.** Die Schlucht ist Tiefe, nicht Bauland; Türme stehen an ihren Kanten. | Die Schlucht macht die kurze Fluglinie sichtbar: Dort, wo man nicht bauen kann, fliegt etwas drüber. |
| D-378 | **Flieger ab Welle 3, zuerst allein**: Welle 3 bringt nur wenige Schattenflieger (Einführung, Rolle `intro` der Gruppe), danach gemischt mit Bodengegnern. Kein Boss. Zehn Wellen nach dem Bogen aus A-8. | Ein neues Ding allein zeigen, bevor es sich mischt (Säule „leicht zu verstehen“). |
| D-379 | **Wach- und Blitzturm treffen Flieger** (`hitsAir` in der Missionsdatei, wie in 2-1). Sporenturm nicht. Steinregen, Mauer und Furt wirken nicht auf Flieger (D-363 bis D-365). | R2-A: Regel steht schon, 2-2 setzt sie nur ein. |
| D-380 | **Labor**: Sporenturm allein verliert, Wachturm allein verliert, die gute Mischung gewinnt mit Zielreserve um 1,28 (Menschenbot 0,5); die Monokultur-Prüfung (D-071) gilt wie überall. | Die Mission muss die Kombination verlangen, nicht den größten Turm. |
| D-381 | **Neuheit `flyers`** auf der Missionstafel („Neu: Schattenflieger“) und im Knoten der Regionskarte. | Wie `serpentine` in 2-1 (D-370). |

## Architektur

**Kern**
- Missionsdatei `mission-2-2.json`: `map.path` (Boden), `map.airPaths` (eine Fluglinie), `map.zones`,
  `enemies.shadowFlyer` mit `flying: true`, Wellen mit `path` je Gruppe (Bodenwege zuerst, dann
  Fluglinien, `MissionMap.groundRouteCount`).
- `CampaignNovelty.flyers`.
- `labor.json`: Zielwerte für `2-2`.

**App**
- `CampaignTexts`: Text für `flyers`.
- Diorama: `tools/kampfplatz-3d/orte/mission-2-2.json` mit Ortsteil `bruecke` (Seilbrücke über die
  Schlucht) und `schlucht` (Tiefe statt Boden); Bild `map_mission22_ground`.
- Keine neue Darstellung: Flieger, Schatten und Lebensleiste kommen aus R2-A (`EnemyNode.lift`).

## Sicherheit

Neue Missionsdatei wird wie jede beim Laden geprüft (`MissionConfig.validate`): Fluglinie mit
mindestens zwei Punkten, `path` jeder Gruppe innerhalb von Boden- plus Fluglinien.

## Testplan

- Kern: Missionsdatei lädt und besteht die Prüfung; jede Fluglinie endet an der Festung; die
  Fluglinie kreuzt den Bodenweg an drei Inseln (Test misst die Kreuzungen gegen die Inseln).
- Balance: Monokulturen verlieren, die gute Mischung gewinnt beim ersten Spielen (FirstPlay), Labor
  hält die Zielwerte.
- art-check: Diorama-Tests für 2-2 (Höhle am Eingang, Inseln hell, Weg dunkel, Schlucht ohne Insel).
- E2E: Flieger erscheint, liegt über dem Boden, ein Wachturm an der Kreuzung trifft ihn.
- Kontaktabzug: 2-2 im Abzug der CI.
