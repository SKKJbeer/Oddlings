# Kampfplatz als 3D-Diorama (A-4, D-140, D-165)

Baut einen Kampfplatz aus seiner Missionsdatei als einfache 3D-Szene und rendert ihn in
der gemeinsamen Kamera aus `art/asset-vertrag.json` (`kamera`, `sonne`). Das Ergebnis
wird danach mit FLUX im Stil übermalt (Skill `spielgrafik`). Konzept:
[A-4](../../docs/konzepte/a-4-diorama-mission-1.md).

| Datei | Aufgabe |
|---|---|
| `plan.py` | reines Python (Pillow): Szene aus Daten planen (Weg bis ins Tor, Inseln als Grashügel mit Trockenmauer, Torburg mit Mauerstücken aus `festungslage`, Wald im Rand, Landschaft zwischen den Inseln, Grasbüschel am Wegrand), prüft vor dem Rendern, dass nichts Hohes Weg oder Insel verdeckt; schreibt `plan.json` und die Bodentexturen |
| `diorama.py` | Blender (`bpy`): baut die Szene aus `plan.json`, Kamera 40° orthografisch mit Kabinettstreckung, Sonne 135°/45°, Cycles |
| `bauten.py` | Blender: einzelne Bauten mit Alpha in Vertragskamera und -sonne, Fuß auf dem Anker aus dem Vertrag. `torburg` (Torhaus `fortress`, gedreht um `festung.gier`, D-191); Schatten aus einem Schattenfänger. Danach FLUX Bild-zu-Bild 512 und `atlas.py` (Grafik 11) |
| `massstab.py` | Maßstabsbild (D-166): heutige Figuren, Turm und Festung in Zielhöhe auf dem Boden |
| `orte/<mission>.json` | Ort: Zufall, Rand, Licht (gleich `kampfplatzlicht.json`), Texturen, Farben, Landschaft |

Zwei Schlüssel im Ort kamen mit Review 2 (D-210) dazu:

- `ortsteile`: Liste `[art, anzahl, [hmin, hmax], rf, wo]`. Setzt, was einen Ort ausmacht, als
  3D-Teil vor dem Wald: `pilz`, `ruine`, `saeule`, `teich`, `schilf`. `wo` ist `rand` (innerer
  Waldsaum) oder `feld` (Wiese zwischen Weg und Inseln, mindestens 0,9 Zellen vom Weg).
  Grund: Mit FLUX-Stärke 0,3 bleiben Mauern und Inseln heil, aber FLUX malt dann kaum
  noch eigene Deko. Was im Bild zu sehen sein soll, muss schon im Diorama stehen.
- `grastoene`: Faktoren je Farbkanal (R, G, B) für das Gras. Warmes Licht macht Gras
  sonst gelb wie ein Stoppelfeld (Mission 4).

Mission 1 nutzt keinen der beiden Schlüssel, ihr Bild bleibt unverändert.

Gelände mit Regel (A-7, D-238) liest `plan.py` aus der Missionsdatei, nicht aus dem Ort:

- Eine Insel mit `kind: height` ist eine **Anhöhe**: derselbe Grashügel, aber
  `ANHOEHE` (2,5)-mal so hoch, mit einer Stirn aus gesetztem Stein (Farbe `fundament`) und
  einer geschlossenen Mauer aus größeren Steinen. So liest man ein altes Fundament.
- `map.fords` sind **Furten**: helles, flaches Wasser über dem Weg (Farbe `furt` im Ort,
  sonst ein kühles Türkisgrau), dunkle Uferkante, Trittsteine in der Spur. Heller als die
  Tümpel, damit niemand sie für Deko hält. Maske: `maske-furt.png`.
- Im FLUX-Prompt keine Bauten auf der Anhöhe nennen: Seed 23 in M4 malte sonst ein Haus
  darauf und die Torburg weg.

Für den Eisengipfel (R2-B, 0.70.0) kamen zwei Dinge dazu:

- `wald.art` im Ort: `baum` (Laubbaum, Standard) oder `kiefer` (Stamm, drei gestapelte
  Kegel, Schneehauben in der Farbe `schnee`). Gilt für den ganzen Wald des Orts.
- **Eingang unten oder oben:** Beginnt der Weg am unteren (oder oberen) Rand statt links,
  steht die Höhle dort ebenso weit draußen (`HOEHLE_X`), die Spur beginnt hinter ihr und
  das Maul ist um `dreh` gedreht, damit es ins Feld zeigt (Mission 2-1 kommt von unten).
- **Schlucht** (`schluchten` im Ort, je `[x, y, breite, hoehe]` in Feldern): kein Bauland,
  keine Deko, Felsen auf beiden Kanten, im Boden Fels bis in die Nebeltiefe mit Schneelippe.
  Jedes waagerechte Wegstück, das die Schlucht quert, bekommt eine `bruecke` (Planken mit
  Durchhang, Pfosten, Seile) in `diorama.py`. Mission 2-2.
- **Klippe** (Insel `cliff` in der Missionsdatei, D-389): `diorama.py` hebt sie um `klippe`
  (3,4 Inselhöhen) mit einer Stirn aus nacktem Fels; `plan.py` setzt Felszacken statt
  Trockenmauer auf ihre Kante. **Schneewehe** (`snowdrifts` der Missionsdatei): `plan.py` malt
  weichen Schnee mit blauen Mulden über den Weg (`maske-wehe.png`). Mission 2-3.

## Ablauf (Mission 1, alle anderen genauso)

```bash
M=Packages/OddlingsCore/Sources/OddlingsCore/Resources/Balance/mvp-mission-01.json
python3 tools/kampfplatz-3d/plan.py $M tools/kampfplatz-3d/orte/mission-01.json /tmp/d 64
(cd tools/kampfplatz-3d && $HOME/bpy/bin/python -I diorama.py /tmp/d /tmp/d/render.png 24)
$HOME/bpy/bin/python -I tools/kampfplatz-3d/bauten.py torburg /tmp/torburg.png
# render.png → 1024×576 → FLUX Bild-zu-Bild (STAERKE 0.4 für M1, 0.3 ab M2; VERSCHIEBUNG 0.5) → hochskalieren.sh → atlas.py
python3 tools/kampfplatz-3d/massstab.py <boden.jpg> art/karten/diorama/massstab-mission01.jpg
```

Einzelheiten zu jedem ausgelieferten Bild (Prompt, Seed, Schritte) stehen in
`art/karten/ENTSTEHUNG.md`.

## Kamera

Die Tiefe der Szene wird um 1/sin 40° gestreckt: Eine Bodenzelle erscheint im Bild genau
quadratisch, das Raster der Simulation bleibt gültig, und alles mit Höhe zeigt seine
Seite im selben Winkel wie Türme und Figuren. Erhöhte Inseln werden um ihre Höhe nach
hinten verschoben, damit ihre Oberseite genau die Zellen der Simulation deckt.

## Lizenz und Umgebung

Blender (GPL) ist Werkzeug und läuft nur im Entwicklungscontainer (`pip install bpy` in
eine eigene Umgebung unter `$HOME/bpy`); nichts davon gelangt in die App. Das Skript
liest nur Dateien aus dem Repository und schreibt nur ins angegebene Ziel.
