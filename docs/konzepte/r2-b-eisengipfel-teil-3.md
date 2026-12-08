# Konzept R2-B Teil 3: Mission 2-3 „Frostwehr“ mit Schneewehe und Klippe

Status: Mission, Gelände und Reihenfolge **[ENTSCHIEDEN]** im Region-2-Konzept (Karten S46 bis S49,
Tabelle 2.4 und 2.6), Umsetzung D-382 bis D-389 [gilt] · Stand 08.12.2026 · Version 0.70.2 · Grundlage:
[Region 2 und Weltkarte](region-2-und-weltkarte.md) (2.4 Gelände, 2.6 Missionen), [A-6 Gelände](a-6-gelaende-und-wellenbogen.md),
[Teil 2](r2-b-eisengipfel-teil-2.md).

## Ziel

2-2 hat den Schattenflieger eingeführt. 2-3 gibt dem Spieler zwei Antworten aus dem Gelände in die Hand:
Die **Schneewehe** auf dem Weg bremst die Läufer, aber nie die Flieger, und die **Klippe** am Sattel
trägt einen Turm, der Flieger weiter trifft. Wer die Wehe für die Läufer nutzt und die
Klippe für die Luft, gewinnt; wer nur bremst, lässt die Flieger durch.

## Umfang

- Gelände **Schneewehe** in der Simulation: Rechtecke auf dem Weg (`map.snowdrifts`), Wirkung in
  `terrain.snowdrift.speedFactor` (0,85). Nur Bodengegner. Mit Sporen multipliziert wie die Furt.
- Gelände **Klippe**: eine Insel der Art `cliff`, Wirkung in `terrain.cliff`: Reichweite wie die Anhöhe
  (`rangeFactor`), gegen Flieger `airRangeFactor` (1,56 = Anhöhe 1,2 × 1,3) auf die Grundreichweite, höchstens `maxCells`.
- Mission 2-3 mit Bodenweg, Fluglinie, Wehe, Klippe, elf Wellen, Labor-Zielwerten; Knoten 2-3 mit
  Neuheit `snowAndCliff` („Neu: Schneewehe und Klippe“).
- Tafel am Turm: Die Reichweite nennt ihren Grund („Reichweite · Klippe“), wie bei der Anhöhe.
- Diorama `map_mission23_ground`: Wehe als Schneewall über dem Weg, Klippe als hoher Fels mit
  Felszacken auf der Kante.
- Nicht: Lawine (2-5b), Schildträger (R2-C), 3D-Figur des Fliegers.

## Regeln

| Nr. | Regel | Warum |
|---|---|---|
| D-382 | **Mission 2-3 Frostwehr**: Der Weg kommt oben herein, biegt zweimal und läuft über einen Sattel zur Festung; die Fluglinie zieht schräg von Nordwest zum Tor, an der Klippe vorbei. Elf Wellen, Flieger ab Welle 2 in jeder zweiten, kein Boss. | Konzept 2.6: „Flieger“ ist dort die bekannte Mischung, Gelände die Neuheit. |
| D-383 | **Schneewehe**: Bodengegner in einer Wehe laufen mit `speedFactor` (0,85); Flieger nie (D-363). Kein Kettenbonus. Mit Sporen und Furt wird multipliziert; „kein Stapeln“ gilt nur zwischen Sporentürmen. | Wie die Furt (D-232), damit Gelände eine Regel hat und nicht nur Bild ist. |
| D-384 | **Klippe**: Insel der Art `cliff`, höchstens `maxCells` Felder. Ein Turm darauf hat die Reichweite mal `rangeFactor` wie auf der Anhöhe; gegen Flieger die Grundreichweite mal `airRangeFactor`, mindestens so viel wie am Boden. Sporen bleiben ohne Luft (kein `hitsAir`). | Konzept 2.4: „belohnt Höhe, die Antwort auf Luft“. Über die Grundreichweite, damit die Zahl in den Daten steht, die man liest. |
| D-385 | **Eine Klippe, eine Wehe** in 2-3. Die Wehe liegt dort, wo die Fluglinie den Weg nicht kreuzt: Bremsen hilft gegen Läufer, die Luft braucht die Klippe. | Das Gelände soll eine Wahl zeigen, keine Summe. |
| D-386 | **Tafel**: Die Kachel Reichweite nennt den Grund, „Reichweite · Klippe“ oder „Reichweite · Anhöhe“. Die größere Reichweite gegen Flieger zeigt der Ring nicht eigens. | Kein neuer Schirm; der Ring bleibt eine Linie. Eine eigene Luftzahl prüfen wir nach dem Spieltest. |
| D-387 | **Neuheit `snowAndCliff`**: „Neu: Schneewehe und Klippe“ auf Tafel und Knoten. | Wie `flyers` (D-381). |
| D-388 | **Labor 2-3**: Zielreserve 1,26, Menschenbot 0,5; jede Monokultur verliert (D-071). Gemessen: beste Reserve 1,31, Menschenbot 50 %. Die Wirkung der Klippe hält `SnowAndCliffTests` fest, nicht das Labor: Die Bots bauen nach Wegabdeckung und wählen Gelände nicht eigens. | Die Mission verlangt die Mischung; die Klippe ist die bessere Antwort auf die Flieger, kein Zwang. |
| D-389 | **Diorama**: `plan.py` kennt `cliff` (Fels mit Stirn, höher als eine Anhöhe) und `snowdrifts` (Schneewall über dem Weg, Weg bleibt lesbar); auf der Klippe Felszacken statt Trockenmauer: gewachsener Stein, kein Bauwerk. | Ein Gelände muss man sehen, bevor man es liest. |

## Architektur

- **Kern** (`OddlingsCore`): `MapConfig.snowdrifts: [CellRect]?`, `TerrainConfig.snowdrift`
  (`speedFactor`) und `TerrainConfig.cliff` (`rangeFactor`, `airRangeFactor`, `maxCells`),
  `BuildZone.Kind.cliff`. `MissionMap.isSnowdrift(_:)`, `isCliff(_:)`. `Simulation.rangeFactor(at:)` gilt
  für Anhöhe und Klippe; neu `airRange(of:)` (nur Klippe). `target`, `targets`, `enemiesInRange` nehmen
  eine Luftreichweite mit; `fireTowers` und `aim` geben sie, sodass Bild und Regel dieselbe Zielwahl
  haben. `move` bremst Bodengegner in der Wehe nach der Furt.
- **Prüfung beim Laden** (`ConfigValidation`): Faktoren im Bereich (Wehe in (0, 1], Klippe ≥ 1 und
  `airRangeFactor ≥ rangeFactor`), Wehe berührt den Weg, Gelände ohne Wirkung oder Wirkung ohne Gelände
  ist ein Fehler, wie bei Furt und Anhöhe.
- **App**: `BattleController.terrainName(_:)` ersetzt `isRaised` und liefert „Anhöhe“, „Klippe“ oder
  nichts; `TowerStatTexts` nimmt den Namen. `CampaignTexts` kennt die Neuheit.
- **Labor**: Abdeckung zählt die Luftreichweite auf der Klippe (D-365 gilt weiter).
- Fehlen die Felder, bleibt alles wie bisher; alte Missionen und Prüfsummen bleiben gleich.

## Sicherheit

Nur Daten aus dem App-Bündel, beim Laden geprüft (s. oben). Kein Netz, keine neuen Rechte.

## Testplan

- Kern (`FrostWeirTests`, `SnowAndCliffTests`): Wehe bremst Läufer um den Faktor und Flieger nicht;
  Klippe verlängert die Reichweite am Boden wie die Anhöhe und gegen Flieger um `airRangeFactor`; ein
  Wachturm auf der Klippe trifft einen Flieger, den derselbe Turm daneben nicht erreicht; Prüfung
  meldet Wehe ohne Weg und Klippe ohne Wirkung; 2-3 lädt, Wehe liegt nicht unter der Fluglinie, eine
  Klippe; nur Sporen verliert; Labor: Monokulturen verlieren.
- App: Tafel nennt „Reichweite · Klippe“; 2-3 öffnet nach 2-2; Bodenbild und Licht (bestehender Test).
- E2E: In 2-3 einen Wachturm auf die Klippe bauen; die Tafel nennt die Klippe.
- art-check: `map_mission23_ground` im Vertrag und mit Herkunft; Diorama-Prüfungen laufen für jede Mission.
