# Konzept R2-B Teil 1: Region 2 betreten, Mission 2-1 „Passfuß“

Status: Region, Missionen und Reihenfolge **[ENTSCHIEDEN]** im Region-2-Konzept (Karten S46 bis S49),
Umsetzung D-367 bis D-374 [gilt] · Stand 07.12.2026 · Version 0.70.0 · Grundlage:
[Region 2 und Weltkarte](region-2-und-weltkarte.md), Abschnitte 1.5, 2.2, 2.4, 2.5 und 4.1.

## Ziel

Nach dem Moorkönig reißen seit 0.68.0 die Wolken über dem Eisengipfel auf, aber die Region hatte noch
keine Karte. Ab 0.70.0 fliegt man hinein, landet auf der gemalten Regionskarte des Eisengipfels und
spielt die erste Mission: den Passfuß, einen Weg, der sich in Kehren den Hang hinaufzieht.

R2-B kommt in drei Teilen, weil jede Mission ein eigenes Diorama braucht:

| Teil | Version | Inhalt |
|---|---|---|
| 1 | 0.70.0 | mehrere Regionen im Ablauf, Regionskarte Eisengipfel, Mission 2-1 mit Serpentine, Winter-Bausatz im Diorama |
| 2 | 0.70.1 | Mission 2-2 „Krähenschlucht“ ([Konzept](r2-b-eisengipfel-teil-2.md)), erste Schattenflieger, E2E-Test mit Fliegern |
| 3 | 0.70.2 | Mission 2-3 „Frostwehr“, Gelände Schneewehe und Klippe |

## Umfang Teil 1

- Kern: Regionen werden nach `world.json` geladen; Spielstand, Ausrüstung, Helden und Labor kennen
  alle gebauten Regionen.
- App: Der Ablauf hält alle Regionen, die Regionskarte zeigt die Region des gewählten Knotens.
- Region 2 mit allen neun Hauptknoten auf der Karte, gebaut ist 2-1, der Rest steht „in Arbeit“.
- Mission 2-1 „Passfuß“ mit Serpentine und Diorama.
- Bilder: Regionskarte `map_region02`, Kampfplatz `map_mission21_ground`, Torburg im Schnee, Weltbild
  mit eingesetzter Regionskarte.
- Nicht: Flieger in einer Mission (Teil 2), Schneewehe und Klippe (Teil 3), Nebenmissionen N3/N4,
  Musik in tieferer Tonart (eigenes Paket mit dem Ton-Thread).

## Regeln

| Nr. | Regel | Warum |
|---|---|---|
| D-367 | **Alle gebauten Regionen im Ablauf.** `CampaignConfig.world()` lädt die Regionen in der Reihenfolge von `world.json`. Der Ablauf hält sie alle; die **aktive Region ist die des gewählten Knotens**. Betreten einer Region wählt ihren nächsten offenen Knoten. Starten verlangt zusätzlich, dass die Region betretbar ist. | Ein Fortschritt für die Welt (D-355): Knotenkennungen sind weltweit eindeutig, also reicht der Knoten, um die Region zu kennen. Kein zweiter Zustand, der danebenliegen könnte. |
| D-368 | **Kennungen in Region 2** heißen wie im Konzept „2-1“ bis „2-7“, die Missionsdateien `mission-2-1` usw. Im Knoten steht nur die Mission („1“, „5A“), die Region steht im Kopf der Karte („Region 2 · Eisengipfel“). | Kennungen bleiben weltweit eindeutig (D-355), Spielstände von Region 1 gültig; vier Zeichen wären im Kreis zu eng (0.58.1). |
| D-369 | **Ganze Region auf der Karte.** Alle neun Hauptknoten stehen mit Lage und Bedingungen in `region-02.json`; ohne Missionsdatei zeigt die Karte sie „in Arbeit“, sobald ihre Bedingung erfüllt ist (`inPreparation`, wie Region 1 vor 0.28.0); vorher „gesperrt“ wie jeder Knoten. | Der Spieler sieht das Ziel, den Frostwyrm, und die Gabelung von Anfang an. |
| D-370 | **Mission 2-1 Passfuß**: ein Weg, der in vier senkrechten Hangstücken mit drei Haarnadelkehren den Hang quert, zehn Wellen, die volle Mischung aus Region 1 ohne Boss, keine neue Gegnerart. Jede Insel am Hang sieht zwei Hangstücke; die Inseln an den Kehren sehen die Kehre und beide Schenkel. Zielreserve 1,30, Menschenbot 0,55. | Konzept 2.2 und 1.5: Region 2 startet leichter als der Moorkönig, und 2-1 bringt genau eine neue Sache, die Wegform. |
| D-371 | **Das Labor spielt die Welt.** `FirstPlay.all` geht durch alle Regionen in Weltreihenfolge; vor 2-1 sind alle Hauptmissionen von Region 1 mit drei Sternen gewonnen. Zusätzlich gilt für die erste Mission einer neuen Region: Die beste Bauweise gewinnt auch **ohne** Fortschritt mit einer Reserve von mindestens 1,02 (D-347). | Rang und Ausrüstung dürfen helfen, aber wer Region 1 knapp geschafft hat, darf nicht vor 2-1 hängen bleiben. |
| D-372 | **Winter-Bausatz** für Dioramen: Schnee statt Gras als Boden, Fels und verschneite Kiefern im Rand, Bauinseln als Hügel mit Schnee auf der Trockenmauer, die Torburg verschneit (eigenes Bild `fortress_snow`). Ortsteile `fels` und `kiefer` kommen dazu. Licht kühl (`kampfplatzlicht.json`). | Konzept 2.5: gleiche Kamera, gleiche Burg, neuer Ort. |
| D-373 | **Regionskarte Eisengipfel** als Collage aus gemalten Teilen an den Knotenlagen, wie Region 1; sie wird in ihr Rechteck des Weltbilds eingesetzt (D-353). Das Rechteck von `r2` bekommt dafür das Seitenverhältnis 16:10 der Regionskarten. | Match-Cut: Der Flug endet auf demselben Bild. |
| D-374 | **Sterne im Kopf der Regionskarte** zählen nur die gezeigte Region; die Weltkarte zählt alles. Ränge und Helden zählen weiter alle Sterne. | „12 / 60“ in Region 2 mit Sternen aus Region 1 läse sich falsch. |

## Architektur

**Kern**
- `CampaignConfig.bundled(named:)` und `CampaignConfig.world()` (liest `world.json`, nimmt jede
  Region mit `campaign`). `regionOne()` bleibt als Kürzel.
- `[CampaignConfig]` bekommt `node(_:)`, `campaign(containing:)` und `maximumStars`, damit Spielstand
  (`SaveGameCodec.decode`, `SaveStore.load`), Ausrüstung und Helden mit allen Regionen prüfen. Die
  alten Aufrufe mit einer Region bleiben als Kürzel.
- `CampaignNovelty.serpentine` für die Tafel („Neu: Kehren am Hang“).
- Labor: `FirstPlay.all` über `CampaignConfig.world()`; `labor.json` bekommt Zielwerte für `2-1`.

**App**
- `AppFlow.campaigns` ist die geladene Liste; `campaign` wird abgeleitet: die Region des gewählten
  Knotens. `enterRegion` wählt den Knoten. `start`, `mission(for:)`, Fortsetzen und Banner fragen die
  Liste, nicht eine Region.
- `CampaignStyle.mapImage(for:)` = `map_` + Regionskennung ohne Bindestrich.
- `CampaignTexts`: Namen, Kurzkennung und „Lehrt“ für 2-1 bis 2-7, Neuheit `serpentine`.
- Kampfplatz: `BattleStyle` findet das Bild über die Missionskennung wie bisher
  (`map_<mission ohne Bindestrich>_ground`).

**Sicherheit:** keine neuen Eingänge. Region und Mission kommen aus dem Bündel und werden beim Laden
geprüft (`issues`), ein Spielstand mit unbekanntem Knoten verliert nur diesen Knoten (D-022).

## Mission 2-1 „Passfuß“

```
   Kehre Nord        Kehre Nord
  ┌──┐  ┌──┐  ┌──┐
  │  │  │  │  │  └──────── Torburg rechts
  │  │  │  │  │
  │  └──┘  └──┘
  Eingang          Kehre Süd
  links unten
```

- Weg (Zellen): `[2.5,10] → [2.5,1.5] → [5.5,1.5] → [5.5,7.5] → [8.5,7.5] → [8.5,1.5] → [11.5,1.5] →
  [11.5,5.5] → [17,5.5]`: vier Hangstücke, drei Kehren, dann quer zum Tor.
- Inseln: `vorposten` links vom Eingang, `hang-1`, `hang-2` und `hang-3` zwischen den Hangstücken
  (jede sieht zwei davon, Test `testEveryHillsideIslandSeesTwoRuns`), `felsnase` als Anhöhe über der
  ersten Kehre, `kehre-sued` und `kehre-nord` an den Kehren, `oberhang` am letzten Hangstück,
  `letzte-linie` vor dem Tor.
- Gegner: Plünderer, Flitzer, Panzerbestie, Moorhexe, Pilzbalg (Region 1 gemischt), viele Flitzer in
  lockeren Reihen: Blitz springt dann seltener, die Mischung bleibt vorn. Wachturm und Blitz haben
  `hitsAir` für die Flieger ab 2-2.
- Ort: verschneiter Bergwald, Fels, Kiefern, kühles klares Winterlicht (228, 236, 255).
- Labor (Stand 07.12.2026): Blitz allein 0,94 / 0,90, Sporen allein verlieren, beste Mischung 1,23 /
  1,20, Mittel der besten Bauweise 1,22 (Kurve 1,30), Menschenbot 67 %, ohne Fortschritt über 1,02 (Test `testBestBuildWinsTwoOneWithoutProgress`).

## Bilder

| Bild | Wie |
|---|---|
| `map_region02` | Teile mit FLUX (Kiefern von oben, Fels und Klippen, Schneeboden, Pfad im Schnee, Gletschertor), `regionscollage.py` mit einem Satz für Region 2 |
| `map_world` | `weltkarte.py` setzt Region 2 ein |
| `map_mission21_ground` | Diorama mit Winter-Bausatz, FLUX Stärke 0,3 |
| `fortress_snow` | Torburg mit Schnee, `bauten.py`, FLUX 512 |

`art-check` prüft wie bisher: Regionskarte im Weltbild, Kampfplatz deckt seine Inseln, Herkunft je Bild.

## Bedienung

Keine neue Bedienung. Die Kehren erklärt die Karte selbst; auf der Tafel steht „Neu: Kehren am Hang“.

## Testplan

| Ebene | Was |
|---|---|
| Kern | `RegionTwoTests`: Region lädt, Kennungen weltweit eindeutig, 2-1 ohne Bedingung, Rest „in Arbeit“; Spielstand mit Knoten aus beiden Regionen bleibt erhalten; Welt öffnet Region 2 erst nach dem Moorkönig; Mission 2-1 hat drei Hangstücke und zwei Kehren, jede Kehreninsel sieht zwei Stücke, die Anhöhe alle drei |
| Labor | Kurve 2-1 bei 1,30 ± Toleranz, ohne Fortschritt ≥ 1,02, Monokultur verliert, Inselnutzung (`RegionZoneTests`) |
| App | `RegionTwoAppTests`: Ablauf wählt beim Betreten den Knoten 2-1, Sterne im Kopf zählen die Region, Start in gesperrter Region tut nichts, Kartenbild je Region |
| E2E | `WorldE2ETests.testEnterEisengipfelAndStartPassFoot`: Moorkönig besiegt (Startargument) → Weltkarte → Eisengipfel → Regionskarte zeigt 2-1 → Starten → Schlacht läuft |
| Bild | `art-check`: Regionskarte 2 im Weltbild, Kampfplatz 2-1 mit Inseln, Torburg im Schnee mit Herkunft |
