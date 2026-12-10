# Weltkarte: Entstehung (W-1, D-357)

- **Grundbild:** `welt-7.jpg` aus [art/konzept/region-2](../../konzept/region-2/ENTSTEHUNG.md)
  (FLUX.1-schnell lokal, Skill `spielgrafik`), mit Real-ESRGAN auf 2732×1708 hochskaliert
  (`hochskalieren.sh in out 2732x1708`) → `welt-basis.jpg`.
- **Collage:** `weltkarte.py` setzt die gemalte Regionskarte von Region 1 genau in ihr Rechteck aus
  `world.json` ein (weicher Rand, Helligkeit zu 30 % an die Umgebung angeglichen, Farben bleiben).
  Das ist die Grundlage des Match-Cuts: Der Flug endet auf demselben Bild. Spätere Regionskarten
  werden auf dieselbe Weise eingesetzt, sobald ihre Region kommt.
- **Wolken:** drei Wolkenbänke aus dem Grundbild freigestellt (Weiße und geringe Sättigung als
  Deckkraft, Wachstum vom hellsten Punkt, elliptisch ausgeblendet) → `map_cloud_a/b/c`.
- **Ausgabe:** `map_world`, `map_cloud_a`, `map_cloud_b`, `map_cloud_c` in `App/Assets.xcassets/Maps/map_world.imageset` (@3x 2732×1708, @2x 1821×1139) und
  die Wolken als PNG in @3x (Ausschnitt in voller Größe) und @2x.
- **Prüfung:** `art-check`, Klasse `Weltkarte`: Regionskarte liegt im Weltbild (Korrelation über
  0,9 im inneren Ausschnitt, um ein Zehntel verschoben unter 0,6), Wolken haben echte Transparenz.

- **Meer (V-1, 0.87.0):** `meer.py` (am Ende von `weltkarte.py`) nimmt je Seite einen Streifen von
  1,2 % der Breite (nur Meer), entfernt Wolkenreste, spiegelt ihn bis zur Kante 2,4:1 und macht ihn
  zur Kante hin weicher und dunkler → `map_world_sea` (@3x 2050×854). Prüfung: art-check
  `test_meer_verlaengert_das_weltbild_ohne_naht`.

- **Gesperrte Regionen und weiche Wolken (W-2, 0.92.0):** `gesperrt.py` schneidet je Region den
  Ausschnitt um ihr Rechteck (12 % Rand) aus dem Weltbild, entsättigt und dunkelt ihn ab, rundet die
  Ecken und zeichnet die Kante weich → `map_world_locked_r1`, `map_world_locked_r2`, `map_world_locked_r3`,
  `map_world_locked_r4`, `map_world_locked_r5` (halbe
  Auflösung, liegt nur abgedunkelt über dem Weltbild). Dieselbe Datei zeichnet die Flugwolken einmal
  weich vor → `map_cloud_a_soft`, `map_cloud_c_soft`. Vorher rechnete die App Graustufe, Maske und
  Unschärfe in jedem Bild neu (D-571). Prüfung: art-check `test_gesperrte_regionen_und_weiche_wolken`.

Neu erzeugen: `python3 art/karten/welt/weltkarte.py` (braucht Pillow und numpy).
