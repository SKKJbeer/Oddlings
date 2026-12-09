# Karten — Entstehung

## `map_mission26b_ground` (Mission 2-6b Schmiedeherz, 0.82.3, D-435)

08.12.2026, [Konzept R2-D](../../docs/konzepte/r2-d-gabelung.md). Winter-Bausatz wie
`map_mission25b_ground`, Ort `tools/kampfplatz-3d/orte/mission-2-6b.json` (Zufall 63, Licht
240,232,236 wie `kampfplatzlicht.json`). Der Weg kommt links unten herein, steigt zur Esse, läuft im
Mittelstück durch den Felsrücken (`map.tunnels`, wie 2-5b) und fällt danach zum Tor. Mauerreste und
Säulen der alten Schmiede (`ruine`, `saeule`) liegen zwischen den Inseln.

1. **Plan und Render:** `plan.py mission-2-6b.json orte/mission-2-6b.json <ordner> 64`,
   `diorama.py <ordner> render.png 24` → `diorama/mission26b-render.jpg`.
2. **Übermalen:** Render auf 1024 × 576, **Seed 5, Stärke 0,35**, Verschiebung 0,5, Prompt:
   `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, cool clear winter morning light, fresh white snow with soft blue shadows in front of an old dwarven forge, a massive rocky mountain ridge of grey granite with snow on its ledges at the top that a trodden grey-brown gravel trail enters through a dark mine entrance framed with wooden beams and a small warm lantern at the left and leaves through a second mine entrance with wooden beams at the right, the trail comes in from the left, climbs to the ridge and after the mountain turns down to the gate, broken grey stone wall remains and a few fallen stone pillars of an old forge between the plots, low snowy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the trail, short grey castle walls with round towers with snowy blue slate roofs leading into the forest at the right, snowy dark fir trees around the edge with soft shadows, grey granite boulders with snow caps, a cave entrance of snowy boulders at the far left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters` → `diorama/mission26b-rohbild.png`.
3. **Retusche:** `diorama/mission26b-retusche.py rohbild render.png retusche.png`. FLUX malt die
   Mundlöcher als Leitern ohne Öffnung, macht aus der Höhle links einen Felsen und aus der Torburg
   Felsplatten; das Skript setzt diese Stücke weich aus dem Render wieder ein.
4. **Hochrechnen und Atlas:** `hochskalieren.sh retusche gross.png 3096x1677`,
   `atlas.py gross.png map_mission26b_ground 24x13 voll _ App/Assets.xcassets/Maps`.

## `map_mission26a_ground` (Mission 2-6a Eisbruch, 0.80.1, D-430)

08.12.2026, [Konzept R2-D](../../docs/konzepte/r2-d-gabelung.md). Winter-Bausatz wie
`map_mission25a_ground`, Ort `tools/kampfplatz-3d/orte/mission-2-6a.json` (Zufall 61, Licht
228,238,255 wie `kampfplatzlicht.json`). Der Weg kommt links herein und gabelt sich am Abbruch: der
kurze Ast fällt durch den Eisbruch nach unten, der Umweg läuft oben am Grat. Ein zweiter Weg kommt
unten aus der Schlucht. Die Lawine liegt wie in 2-5a als eigenes Bild `prop_avalanche` darüber.

1. **Plan und Render:** `plan.py mission-2-6a.json orte/mission-2-6a.json <ordner> 64`,
   `diorama.py <ordner> render.png 24` → `diorama/mission26a-render.jpg`.
2. **Übermalen:** Render auf 1024 × 576, **Seed 5, Stärke 0,35**, Verschiebung 0,5, Prompt:
   `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, cool clear winter morning light, a broken glacier icefall with fresh white snow and soft blue shadows, a few pale turquoise ice blocks and thin blue crevasses between the building plots, a trodden grey-brown gravel mountain trail with pebbles that enters from the left and forks, one branch runs along the snowy ridge at the top to the gate, the other drops through the icefall and runs along the bottom, a second trail comes up from a narrow gorge at the bottom, low snowy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the trail, short grey castle walls with round towers with snowy blue slate roofs leading into the forest at the right, snowy dark fir trees around the edge with soft shadows, grey granite boulders with snow caps, a cave entrance of snowy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters` → `diorama/mission26a-rohbild.png`.
3. **Retusche:** `diorama/mission26a-torburg.py rohbild render.png retusche.png`. FLUX macht aus
   der Torburg dunkle Felsplatten ohne Turmdächer; das Skript setzt Mauern und Türme weich aus dem
   Render wieder ein, Vorplatz und Wald bleiben gemalt.
4. **Hochrechnen und Atlas:** `hochskalieren.sh retusche gross.png 3096x1677`,
   `atlas.py gross.png map_mission26a_ground 24x13 voll _ App/Assets.xcassets/Maps`.

## `map_mission25b_ground` (Mission 2-5b Tiefenhalle, 0.72.1, D-424)

08.12.2026, [Konzept R2-D](../../docs/konzepte/r2-d-gabelung.md). Winter-Bausatz wie
`map_mission25a_ground`, Ort `tools/kampfplatz-3d/orte/mission-2-5b.json` (Zufall 57, Licht
236,236,250 wie `kampfplatzlicht.json`). Der Weg verschwindet nach drei Feldern im Felsrücken und
kommt rechts wieder heraus: `plan.py` legt über die Strecke im Berg (`map.tunnels`) einen Rücken aus
Felsbrocken, der zum oberen Rand hin wächst, an beiden Enden einen Höhlenbuckel mit Balkenrahmen und
Laterne (`mundloch`), und lässt den Weg darunter weg.

1. **Plan und Render:** `plan.py mission-2-5b.json orte/mission-2-5b.json <ordner> 64`,
   `diorama.py <ordner> render.png 24` → `diorama/mission25b-render.jpg`.
2. **Übermalen:** Render auf 1024 × 576, **Seed 5, Stärke 0,35**, Verschiebung 0,5, Prompt:
   `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, cool clear winter morning light, fresh white snow with soft blue shadows in a mountain valley, a long massive rocky mountain ridge of grey granite with snow on its ledges at the top that a trodden grey-brown gravel trail enters through a dark mine entrance framed with wooden beams and a small warm lantern at the left and leaves through a second mine entrance with wooden beams at the right, the trail then turns down to the gate, low snowy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the trail, short grey castle walls with round towers with snowy blue slate roofs leading into the forest at the right, snowy dark fir trees around the edge with soft shadows, grey granite boulders with snow caps, a cave entrance of snowy boulders at the far left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters` → `diorama/mission25b-rohbild.png`.
3. **Retusche:** `diorama/mission25b-mundloch.py rohbild retusche.png`. FLUX malt die Rahmen, aber
   kein Loch dahinter, und setzt rechts oben eine kleine Figur in den Schnee; das Skript legt dunkle
   Öffnungen in die Rahmen und deckt die Figur mit Schnee von daneben zu.
4. **Hochrechnen und Atlas:** `hochskalieren.sh retusche gross.png 3096x1677`,
   `atlas.py gross.png map_mission25b_ground 24x13 voll _ App/Assets.xcassets/Maps`.

## `map_mission25a_ground` (Mission 2-5a Gletscherweg, 0.72.0, D-416)

08.12.2026, [Konzept R2-D](../../docs/konzepte/r2-d-gabelung.md). Winter-Bausatz wie
`map_mission24_ground`, Ort `tools/kampfplatz-3d/orte/mission-2-5a.json` (Zufall 55, Licht
230,238,255 wie `kampfplatzlicht.json`). Der Weg gabelt sich gleich nach dem Eingang: der kurze Ast
quert das Feld in der Mitte, der Umweg läuft oben unter dem Hang. Die Lawine ist nicht Teil des
Bodens, sie liegt im Spiel als eigenes Bild `prop_avalanche` darüber.

1. **Plan und Render:** `plan.py mission-2-5a.json orte/mission-2-5a.json <ordner> 64`,
   `diorama.py <ordner> render.png 24` → `diorama/mission25a-render.jpg`.
2. **Übermalen:** Render auf 1024 × 576, **Seed 5, Stärke 0,35**, Verschiebung 0,5, Prompt:
   `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, cool clear winter morning light, a frozen glacier ice field in the middle with pale turquoise ice and thin blue crevasses between the building plots, fresh white snow with soft blue shadows, a trodden grey-brown gravel mountain trail with pebbles that forks right after the entrance at the left, one branch crossing the ice field, the other branch running along the snowy hillside at the top to the gate, low snowy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the trail, short grey castle walls with round towers with snowy blue slate roofs leading into the forest at the right, snowy dark fir trees around the edge with soft shadows, grey granite boulders with snow caps, a cave entrance of snowy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
   Ohne Retusche (keine Wehe). FLUX malt bei Stärke 0,35 kein Eis ins Feld; der Ort bleibt
   verschneit wie 2-4, damit die Region einheitlich wirkt → `diorama/mission25a-rohbild.png`.
3. **Hochrechnen und Atlas:** `hochskalieren.sh rohbild gross.png 3096x1677`,
   `atlas.py gross.png map_mission25a_ground 24x13 voll _ App/Assets.xcassets/Maps`.

## `map_mission24_ground` (Mission 2-4 Runentor, 0.71.0, D-395)

08.12.2026, [Konzept R2-C](../../docs/konzepte/r2-c-schildtraeger.md). Winter-Bausatz wie
`map_mission23_ground` ohne Klippe, Ort `tools/kampfplatz-3d/orte/mission-2-4.json` (Zufall 54, Licht
232,238,255 wie `kampfplatzlicht.json`). Der Weg fällt in den Kessel, läuft unter der Hangkante und
biegt auf das Torfeld; die Schneewehe liegt auf der langen Geraden zwischen Hangkante und Graben.

1. **Plan und Render:** `plan.py mission-2-4.json orte/mission-2-4.json <ordner> 64`,
   `diorama.py <ordner> render.png 24` → `diorama/mission24-render.jpg`.
2. **Übermalen:** Render auf 1024 × 576, **Seed 5, Stärke 0,35**, Verschiebung 0,5, Prompt:
   `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, cool clear winter morning light, fresh white snow with soft blue shadows, a soft snow drift lying across the trail at the bottom, a winding trodden grey-brown gravel mountain trail with pebbles dropping into a snowy hollow, a long straight stretch along a hillside and a turn up to the gate field, low snowy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the trail, short grey castle walls with round towers with snowy blue slate roofs leading into the forest at the right, snowy dark fir trees around the edge with soft shadows, grey granite boulders with snow caps, a cave entrance of snowy boulders at the top left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
   **Retusche:** FLUX ließ die Wehe als blauen Fleck mit Streifen stehen. Darüber neun überlappende
   Ellipsen auf den Feldern 8 und 9, nur auf dem Weg (Zeile 7), Licht von links oben, Schatten nach
   rechts unten, wie in 2-3. Skript: `diorama/mission24-wehe.py <rohbild> <aus>` →
   `diorama/mission24-rohbild.png`.
3. **Hochrechnen und Atlas:** `hochskalieren.sh rohbild gross.png 3096x1677`,
   `atlas.py gross.png map_mission24_ground 24x13 voll _ App/Assets.xcassets/Maps`.

## `map_mission23_ground` (Mission 2-3 Frostwehr, 0.70.2, D-385, D-389)

08.12.2026, [Konzept R2-B Teil 3](../../docs/konzepte/r2-b-eisengipfel-teil-3.md). Winter-Bausatz wie
`map_mission22_ground` ohne Schlucht, Ort `tools/kampfplatz-3d/orte/mission-2-3.json` (Zufall 53, Licht
236,238,255 wie `kampfplatzlicht.json`). Neu im Plan: die **Klippe** (Insel `cliff`, 3,4 Inselhöhen,
Stirn aus nacktem Fels, Felszacken statt Trockenmauer) und die **Schneewehe** (`snowdrifts`, weicher
Schnee über dem Weg).

1. **Plan und Render:** `plan.py mission-2-3.json orte/mission-2-3.json <ordner> 64`,
   `diorama.py <ordner> render.png 24` → `diorama/mission23-render.jpg`.
2. **Übermalen:** Render auf 1024 × 576, **Seed 5, Stärke 0,35**, Verschiebung 0,5, Prompt:
   `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, cool clear winter morning light, fresh white snow with soft blue shadows, a deep soft snow drift lying across the trail in the middle, a tall rocky granite cliff outcrop with a flat snowy top in the middle of the field, a winding trodden grey-brown gravel mountain trail with pebbles, low snowy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the trail, short grey castle walls with round towers with snowy blue slate roofs leading into the forest at the right, snowy dark fir trees around the edge with soft shadows, grey granite boulders with snow caps, a cave entrance of snowy boulders at the top left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
   **Retusche:** FLUX malte die Wehe als hellblauen Stern, der über den Weg hinausstrahlte. Die
   Stelle (1024 × 576, 452,178 bis 636,310) ist mit Schnee aus demselben Bild (640,120 bis
   700,160, gemittelt, mit leichtem Rauschen) gefüllt, der Weg mit dem sauberen Stück links davon
   (362 bis 452) fortgesetzt und die Wehe neu gesetzt: neun überlappende Ellipsen auf den Feldern
   7 bis 10, Licht von links oben, Schatten nach rechts unten; die Insel `mauerkrone` samt Vorderkante
   bleibt unberührt. Skript: `diorama/mission23-wehe.py` → `diorama/mission23-rohbild.png`.
3. **Hochrechnen und Atlas:** `hochskalieren.sh rohbild gross.png 3096x1677`,
   `atlas.py gross.png map_mission23_ground 24x13 voll _ App/Assets.xcassets/Maps`.

## `map_mission22_ground` (Mission 2-2 Krähenschlucht, 0.70.1, D-375, D-377)

07.12.2026, [Konzept R2-B Teil 2](../../docs/konzepte/r2-b-eisengipfel-teil-2.md). Winter-Bausatz wie
`map_mission21_ground`, Ort `tools/kampfplatz-3d/orte/mission-2-2.json` (Zufall 52, Licht
228,236,255). Neu ist die **Schlucht** (`schluchten: [[3,-3,4,15]]`): `plan.py` lässt dort weder
Insel noch Deko zu, setzt Felsen auf beide Kanten und malt im Boden Fels bis in die Nebeltiefe
mit Schneelippe; über das waagerechte Wegstück, das die Schlucht quert, legt `diorama.py` eine
**Seilbrücke** (`bruecke`: Planken mit Durchhang, Pfosten, Seile).

1. **Plan und Render:** `plan.py mission-2-2.json orte/mission-2-2.json <ordner> 64`,
   `diorama.py <ordner> render.png 24` → `diorama/mission22-render.jpg`.
2. **Übermalen:** Render auf 1024 × 576, **Seed 5, Stärke 0,35**, Verschiebung 0,5, Prompt:
   `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, cool clear winter morning light, fresh white snow with soft blue shadows and gentle snow drifts, a deep narrow rocky chasm with sheer grey granite cliff walls and icy blue mist far below running from top to bottom through the scene, a wooden rope bridge with planks crossing the chasm near the bottom, a winding trodden grey-brown gravel mountain trail with pebbles, low snowy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the trail, short grey castle walls with round towers with snowy blue slate roofs leading into the forest at the right, snowy dark fir trees around the edge with soft shadows, grey granite boulders with snow caps along the chasm rims, a cave entrance of snowy boulders at the top left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
   Ohne Retusche → `diorama/mission22-rohbild.png` (FLUX macht aus den Mauertürmen der Torburg
   Felsen; die Torburg steht im Spiel als eigenes Bild `fortress_snow` darüber).
3. **Hochrechnen und Atlas:** `hochskalieren.sh rohbild gross.png 3096x1677`,
   `atlas.py gross.png map_mission22_ground 24x13 voll _ App/Assets.xcassets/Maps`.

## `map_mission21_ground` (Mission 2-1 Passfuß, 0.70.0, D-370, D-372)

07.12.2026, [Konzept R2-B Teil 1](../../docs/konzepte/r2-b-eisengipfel-teil-1.md). Erster
Kampfplatz im Schnee, Ablauf wie die Dioramen von Region 1 (Abschnitte weiter unten) mit dem
Winter-Bausatz aus `tools/kampfplatz-3d/orte/mission-2-1.json` (Zufall 41, Licht 228,236,255
wie `kampfplatzlicht.json`, `boden: schnee`, Wald aus Kiefern mit Schneehauben, Felsen im
Saum und auf der Wiese). Texturen: `region02/textur-schnee-rohbild.jpg` und
`region02/textur-pfad-rohbild.jpg` (siehe `map_region02`). Der Weg kommt von unten; die Höhle
steht dort, ihr Maul zeigt ins Feld (`plan.py`, `eingang`).

1. **Plan und Render:** `plan.py mission-2-1.json orte/mission-2-1.json <ordner> 64`,
   `diorama.py <ordner> render.png 24` → `diorama/mission21-render.jpg`.
2. **Übermalen:** Render auf 1024 × 576, **Seed 5, Stärke 0,35**, Verschiebung 0,5, Prompt:
   `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, cool clear winter morning light, fresh white snow with soft blue shadows and gentle snow drifts, a winding trodden grey-brown gravel mountain trail with pebbles climbing in hairpin turns, low snowy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the trail, short grey castle walls with round towers with snowy blue slate roofs leading into the forest at the right, snowy dark fir trees around the edge with soft shadows, in the surrounding forest edge only: grey granite boulders with snow caps, a few dry winter grass tufts, a cave entrance of snowy boulders at the bottom, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
   **Retusche:** FLUX malte auf die Anhöhe `felsnase` eine Hütte; die Stelle (1024 × 576,
   418,160 bis 528,252, weiche Kante 5 px) ist mit dem Render überdeckt → `diorama/mission21-rohbild.png`.
3. **Hochrechnen und Atlas:** `hochskalieren.sh rohbild gross.png 3096x1677`,
   `atlas.py gross.png map_mission21_ground 24x13 voll _ App/Assets.xcassets/Maps`.

**Verworfen:** ein erster Durchgang mit Seed 13, Stärke 0,3 (Weg begann links an der Höhle
statt unten, Hütte auf der Anhöhe, Felsflecken auf den Inseln), Seed 13, Stärke 0,35 auf dem
neuen Render (wieder ein Haus auf der Anhöhe, die Mauern der Torburg als dunkle Maschinen).
Geprüft mit `test_bild_zeigt_die_inseln_als_grashuegel` und `test_weg_und_wald_liegen_richtig`,
die im Schnee Schnee statt Gras und Kies statt Erde verlangen.

## `map_region02` (Regionskarte Eisengipfel, 0.70.0, D-373)

07.12.2026, [Konzept R2-B Teil 1](../../docs/konzepte/r2-b-eisengipfel-teil-1.md). Gebaut wie
`map_region01` (weiter unten): Collage aus gemalten Teilen, damit Lichtungen, Wege und Gebiete
pixelgenau unter den Knoten aus `region-02.json` liegen. Teile unter `region02/`, FLUX.1-schnell,
euler, 4 Schritte, Stil-Teil `stylized 3D cartoon game asset, hand-painted textures, soft cool winter sunlight from top left, seen from directly above, top-down view`:

- `textur-schnee-rohbild.jpg`, **Seed 31**, 512: `seamless ground texture of fresh mountain snow with soft blue shadows, tiny sparkles and a few small grey pebbles poking through, <Stil>, uniform pattern filling the whole image, no objects, no paths`. Die Kiesel als dunkle Flecken herausgenommen (Schwelle 228, Maximumfilter 21, mit weichgezeichnetem Schnee aufgefüllt).
- `textur-pfad-rohbild.jpg`, **Seed 31**, 512: `seamless ground texture of a trodden mountain trail of grey-brown gravel and packed earth with thin patches of snow, <Stil>, uniform pattern filling the whole image, no objects`. Ausschnitt (170, 0, 340, 512).
- `blatt-kiefern.png`, **Seed 22**, 768: `sprite sheet of six separate round snowy fir tree crowns seen from directly above, dark green pine needles with white snow resting on the branches, each tree isolated and evenly spaced on a plain flat dark slate grey background, stylized 3D cartoon game asset, hand-painted textures, soft cool winter sunlight from top left, top-down view, no ground, no text`. Mit `zerlegen.py` in sechs Kiefern. **Verworfen:** Seed 31 auf weißem Grund (blaue Schneeflocken statt Bäume: der weiße Schnee verschwand im Grund).
- `blatt-felsen.png`, **Seed 31**, 512: `sprite sheet of six separate grey granite mountain boulders and rock outcrops with snow caps and small ice crystals, each isolated and evenly spaced on a plain white background, <Stil>, no ground, no text`. Zerlegt in vier Felsen.
- `eistor.png`, **Seed 31**, 512: `a fantasy glacier gate seen from above, a huge arch of blue ice and snowy grey rock blocking a mountain pass, icicles, frozen dark cave mouth, isolated on a plain white background, <Stil>, no text`. `freistellen.py … isnet-general-use 0`; steht am Boss-Knoten 2-7.

Zusammensetzen: `SATZ=art/karten/region02/satz.json regionscollage.py region-02.json <teile> aus.jpg 2400`
(Schnee als Grund, Pfad als Weg, Kiefern als Wald, Felsen in beiden Gebieten, Eistor als
Boss; Farben, Licht und Schatten aus `satz.json`), dann `atlas.py aus.jpg map_region02
2400x1500px voll _ App/Assets.xcassets/Maps`. Ohne `SATZ` baut das Skript `map_region01`
bytegleich wie zuvor. Danach `art/karten/welt/weltkarte.py` (Region 2 im Weltbild, Rand endet
an der Küste, die gemalten Wolken bleiben darüber).

## `map_missionn1_ground`, `map_missionn2_ground` (Nebenmissionen N1 und N2, 0.66.0, D-322)

06.12.2026. [Konzept P3-5](../../docs/konzepte/p3-5-nebenmissionen.md). Bekannter Ort mit
neuem Weg: N1 steht auf der Lichtung von Mission 1, N2 im Pilzhain von Mission 3. Ablauf
wie die Dioramen von M1 und M3 (Abschnitte darunter), mit eigenem Plan aus der
Missionsdatei:

1. **Plan:** `plan.py mission-n1.json orte/mission-n1.json <ordner> 64` (Ort = Kopie von
   `mission-01.json`), `plan.py mission-n2.json orte/mission-n2.json <ordner> 64` (Kopie von
   `mission-03.json` mit den Pilzen als 3D-Teile). Licht aus `kampfplatzlicht.json`
   (N1 wie M1, N2 wie M3).
2. **Render:** `diorama.py <ordner> render.png 24` → `diorama/missionn1-render.jpg`,
   `diorama/missionn2-render.jpg`.
3. **Übermalen:** Render auf 1024 × 576, Verschiebung 0,5.
   - N1: **Seed 5, Stärke 0,4**, Prompt wie `map_mission01_ground` ab 0.47.0 →
     `diorama/missionn1-rohbild.png`. Wie bei M1 malt FLUX die Mauerstücke an der Torburg
     als Felsen; behalten.
   - N2: **Seed 17, Stärke 0,3**, Prompt wie M3 in 0.51.0 → `diorama/missionn2-rohbild.png`.
   Beide im ersten Versuch behalten: Weg, sieben Bauinseln mit Trockenmauer und Torburg
   stehen, wo der Plan sie hat.
4. **Hochrechnen und Atlas:** `hochskalieren.sh rohbild gross.png 3096x1677`,
   `atlas.py gross.png map_missionn1_ground 24x13 voll _ App/Assets.xcassets/Maps` (N2 ebenso).

## `map_mission01_ground` (Mission 1, Lichtung im Flüsterwald)

### Ab 0.47.0: Grashügel, Torburg, Weg ins Tor (Grafik 11, D-191, D-192, D-194)

[Konzept Grafik 11](../../docs/konzepte/grafik-11-kampfplatz-in-der-welt.md). Ablauf wie
darunter (A-4), mit neuem Plan: Inseln sind Grashügel (Höhe 0,16, gerundete Ecken,
Trockenmauer in zwei Lagen), der Weg endet im Tor der Torburg (`festungslage`, Werte
`festung` im Vertrag), davor Pflaster, zwei kurze Mauerstücke mit Ecktürmen (Zinnen nur
außen) in den Wald, Grasbüschel am Wegrand, kein heller Festungsplatz mehr. Die Torburg
selbst ist ein eigenes Bild (`fortress`, siehe `art/spielfeld/ENTSTEHUNG.md`).
Übermalt mit **Seed 5**, Stärke 0,4, Verschiebung 0,5, Prompt:
`hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, warm afternoon light, lush deep green meadow with small flowers, a winding packed-dirt road with grass tufts along its edges, low grassy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, round leafy forest trees around the edge with soft shadows, small bushes, mossy rocks scattered in the grass, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
Beobachtet: FLUX hat das nördliche Mauerstück als Felsrippe gemalt und das südliche als
niedrige Hofmauer um das Pflaster; beides liest sich als Teil des Geländes, also behalten.
Vergleich: `art/review/welt/c-vorher-nachher.jpg`.

### 0.32.0 bis 0.45.0: Diorama mit Bauinseln (A-4, D-140, D-165)

Konzept: [A-4](../../docs/konzepte/a-4-diorama-mission-1.md). Gleiche Fläche wie zuvor
(24 × 13 Zellen, Rand 4 × 2), aber aus einer 3D-Szene in der gemeinsamen Kamera.

1. **Plan:** `tools/kampfplatz-3d/plan.py mvp-mission-01.json orte/mission-01.json <ordner> 64`
   (Zufall 7, Licht 255,238,210 wie `kampfplatzlicht.json`, Texturen aus `region01/`).
2. **Render:** `diorama.py <ordner> render.png 24` (Blender Cycles, 1536 × 832, 24 Proben,
   Sonne 135°/45°, Energie 3,5) → `diorama/mission01-render.jpg`.
3. **Übermalen:** Render auf 1024 × 576, `INIT=init.png STAERKE=0.4 VERSCHIEBUNG=0.5
   erzeugen.sh aus 5 "<prompt>" 1024x576` → `diorama/mission01-rohbild.png`. Prompt:
   `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, warm afternoon light, lush deep green meadow with small flowers, a winding packed-dirt road, raised square building plots of packed earth framed by grey field stones, round leafy forest trees around the edge with soft shadows, small bushes, mossy rocks and tree stumps scattered in the grass, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, no text, no characters`.
4. **Hochrechnen:** `hochskalieren.sh rohbild aus 3096x1677`, `atlas.py aus
   map_mission01_ground 24x13 voll _ App/Assets.xcassets/Maps`.

Maßstabsbild `diorama/massstab-mission01.jpg` (`massstab.py`, D-166) und
`diorama/vorher-nachher-mission01.jpg` zum Vergleich. Die Fassung darunter (Grafik 05)
galt bis 0.29.1.

### Bis 0.29.1: gemalte Lichtung (Grafik 05)

Grafik 05 (26.10.2026, [Konzept](../../docs/konzepte/grafik-05-kampfplatz.md)).
Das Bild deckt das Feld **plus 4 Zellen Rand links und rechts und 2 oben und
unten** (24 × 13 Zellen). Der Rand ist Wald und füllt die Karte unter der
Kopfleiste: auf dem iPhone bis 22,7 Zellen breit, auf dem iPad bis 11,3 hoch. Der Weg liegt auf der
Geometrie aus `mvp-mission-01.json` (`map.path`), Bäume nur im Rand.

1. **Collage:** `kampfplatz.py mvp-mission-01.json <teile> aus.png 130 4x2` mit den
   Teilen der Kampagnenkarte (Gras, Weg, Bäume, Höhle; zerlegt aus
   `region01/`, siehe unten). Zufall fest (`random.Random(7)`). Auf 1024 × 576
   verkleinert → `mission01-collage.png` (1152 × 640 lief über den Speicher).
2. **Übermalen:** `INIT=mission01-collage.png STAERKE=0.4 VERSCHIEBUNG=0.5
   erzeugen.sh aus 5 "<prompt>" 1024x576` → `mission01-rohbild.png`. Prompt:
   `mobile strategy game battlefield seen from directly above, a sunlit forest clearing surrounded by dense round tree canopies, stylized 3D cartoon render, hand-painted textures, vibrant saturated colors, lush green grass with subtle variation and small flowers, a winding packed brown dirt path with small pebbles and grass tufts along its edges, a dark rocky goblin cave entrance on the left, warm afternoon light from top left, soft tree shadows, highly detailed, no buildings, no characters, no text, no letters, full bleed`.
   Das Übermalen vereinheitlicht Licht und Malstil von Gras, Weg und Wald.
3. **Hochrechnen:** `hochskalieren.sh rohbild aus 3096x1677` (Real-ESRGAN x4
   anime 6B, Lanczos), `atlas.py aus map_mission01_ground 24x13 voll _
   App/Assets.xcassets/Maps` (JPEG, Qualität 88).

**Verworfen:** die erste Fassung (0.5.2 bis 0.10.3): Wiese ohne Rand mit
rechtwinkligem Sandband, gemalt nach `karte_zusammensetzen.py`. Flach, ohne
Wald, nicht aus derselben Welt wie die Kampagnenkarte (Steffen, 26.10.2026:
„sieht noch billig und nicht abgestimmt mit dem rest aus").
Dazu eine Zwischenfassung mit 2 Zellen Rand ringsum (20 × 13): Im
Simulator-Probelauf blieben links und rechts je 1,3 Zellen leer, weil die Karte
unter der Kopfleiste breiter ist als der Bildschirm.

## `map_region01` (Kampagnenkarte Region 1, Flüsterwald)

Collage aus gemalten Einzelteilen, nicht als Ganzes gemalt. Die App setzt die
Knoten an feste Anteile der Fläche (`region-01.json`), und Bild-zu-Bild über
eine Vorlage hat die Lichtungen nie unter die Knoten gelegt (gemessen 26.10.2026:
Stärke 0,3 bis 0,6, 4 bis 16 Schritte, mehrere leichte Durchgänge). Hier liegen
Lichtungen, Wege, Sumpf, Ruinen und die Bosshöhle pixelgenau, nur die Teile sind
gemalt. Alle Bilder FLUX.1-schnell (Apache 2.0), euler, 4 Schritte, unter
`region01/`.

1. **Teile** (Stil-Teil `stylized 3D cartoon game asset, hand-painted textures, soft warm sunlight from top left, seen from directly above, top-down view`):
   - `blatt-baeume.jpg`, Seed 21, 768 × 768: `sprite sheet of six separate round fantasy forest tree canopies, lush deep green leaves with golden sunlit highlights, each tree isolated and evenly spaced on a plain white background, <Stil>, no ground, no text`. Zerlegt mit `zerlegen.py` (9 Bäume), dann je Baum Farbton im Bereich 25–75 (HSV, 0–255) um +14 Richtung Grün, Helligkeit × 0,82, Sättigung × 0,85.
   - `blatt-ruinen.jpg`, Seed 24, 768 × 768: `sprite sheet of six separate crumbling grey stone ruin pieces, broken walls, fallen pillars, mossy blocks, each isolated on a plain white background, <Stil>, no text`. Zerlegt (7 Teile).
   - `hoehle-rohbild.jpg`, Seed 25, 512 × 512: `a dark jagged rocky goblin lair entrance with spikes, bones and two burning torches, isolated on a plain white background, <Stil>, no text`. `freistellen.py … isnet-general-use 0`.
   - `textur-gras-rohbild.jpg`, Seed 22, 512: `seamless ground texture of a lush fairy forest meadow, short grass with tiny flowers and clover, <Stil>, uniform pattern filling the whole image, no objects, no paths`. Ausschnitt (170, 170, 512, 512), oben links liegt ein Lichtschein.
   - `textur-weg-rohbild.jpg`, Seed 23, 512: `seamless ground texture of a packed brown dirt forest path with small pebbles, <Stil>, uniform pattern filling the whole image, no objects`. Ausschnitt (120, 40, 380, 470) ohne die Pflanzen am Rand.
   - Teich: aus `teich-quelle-verworfene-karte.jpg` (Seed 11, Stärke 0,5 über die Vorlage von `regionsvorlage.py`, Stand 0.9.1), freigestellt mit isnet ohne Kontur. Der einzige Teil aus dem verworfenen Weg; er wird in der Karte gedreht und skaliert.
2. **Zusammensetzen:** `regionscollage.py region-01.json <teile> aus.png 2400` (Zufall mit festem Seed 5), dann `atlas.py aus.png map_region01 2400x1500px voll _ App/Assets.xcassets/Maps`.

**Verworfen:** `verworfen-blatt-teiche.jpg` (Seed 26): eckige Kästen mit
Plastikrand, auf der Karte wie Schachteln. Blätter in 1024 × 1024 liefen auf dem
Container über den Speicher (sd-cli, 14 GB), deshalb 768.

## `map_mission04_ground`, `map_mission05a_ground`, `map_mission07_ground` ab 0.58.0: Anhöhe und Furt (A-7, D-238)

30.11.2026, [Konzept](../../docs/konzepte/a-7-gelaende-in-region-1.md). Ablauf wie R2-2
(Abschnitte weiter unten), neu im Plan: Inseln mit `kind: height` sind 2,5-mal so hoch mit
einer Stirn aus gesetztem Stein, `map.fords` liegen als helles Wasser mit Trittsteinen über
dem Weg (`tools/kampfplatz-3d/README.md`). Neu gerendert, Stärke 0,3, Verschiebung 0,5.
Retusche: ein Stück desselben Bildes (oder des Renders) mit weicher Kante darübergelegt.

- M4: **Seed 5** → `diorama/mission04-rohbild.png`. Prompt: `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, warm golden late afternoon light, lush deep green meadow with small flowers, fresh green grass despite the warm light, a winding packed-dirt road with grass tufts along its edges, low green grassy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, round leafy forest trees around the edge with long soft shadows, in the surrounding forest edge only: crumbling grey stone ruin walls and fallen mossy pillars, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
  Retusche: eine Figur auf dem Weg mit Weg darunter überdeckt; den Brunnen, den FLUX auf den
  Torplatz malte, durch den Torplatz aus dem Render ersetzt (die Torburg ist ein eigenes Bild
  darüber); die Vorderkanten von `kehre-ost`, `ruinenhof` und `letzte-linie` um gut die Hälfte
  entsättigt, die Steine waren violett.
  **Verworfen:** Seed 23 zweimal (mit dem alten Prompt „building plot raised higher on an
  old foundation“ ein Haus auf der Anhöhe und keine Torburg; ohne ihn ein Felsblock statt der
  Anhöhe).
- M5a: **Seed 13** → `diorama/mission05a-rohbild.png`. Prompt: `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, soft greenish dusk light, olive mossy marsh grass, a winding packed-dirt road with grass tufts along its edges, low grassy hills as building plots framed by dry stone walls of grey field stones, a shallow clear ford of bright water across the road with flat stepping stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, gnarled swamp trees around the edge with soft shadows, in the surrounding forest edge only: reeds, cattails and small dark bog ponds with lily pads, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
  Retusche: einen Kiesweg mit Rondell oben in der Mitte (sah aus wie ein zweiter Weg) und ein
  Brett auf dem Weg mit Gras und Weg daneben überdeckt. **Verworfen:** Seed 5 (Schriftzeichen
  über dem Steg, Torplatz als Brunnen).
- M7: **Seed 13** → `diorama/mission07-rohbild.png`. Prompt: `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, eerie greenish storm light with soft mist, no moon, no sky, the clearing itself well lit, deep green mossy grass, a winding packed-dirt road with grass tufts along its edges, low grassy hills as building plots framed by dry stone walls of grey field stones, a shallow clear ford of bright water across the road with flat stepping stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, hollow swamp trees around the edge, in the surrounding forest edge only: mossy standing stones, crooked antler totems and tall reeds, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
  Die Anhöhe malt FLUX als achteckiges Fundament, die Furt mit Trittsteinen. Retusche: einen
  Baum und Schutt auf der hinteren Hälfte der Anhöhe mit ihrem eigenen Gras überdeckt, dort
  wird gebaut. **Verworfen:** Seed 5 (Torburg fehlt, goldene Kugel auf der Lichtung, Anhöhe
  als Halbkreis).

Vergleich: `diorama/vorher-nachher-mission04.jpg`, `…-mission05a.jpg`, `…-mission07.jpg`
(0.54.0 gegen 0.58.0). Die Fassungen darunter galten bis 0.57.0.

## `map_mission06a_ground` ab 0.60.0: zweiter Eingang von Süden (A-9)

02.12.2026, [Konzept](../../docs/konzepte/a-9-mehrere-wege.md). Ablauf wie 0.53.0 (Abschnitt
weiter unten), neu im Plan: `plan.py` zeichnet jeden Weg aus `map.paths`; der zweite Weg kommt
von unten durch eine eigene Öffnung im Wald und mündet vor der östlichen Kehre in den
Hauptweg. Ortsdatei unverändert. Stärke 0,3, Verschiebung 0,5.
- **Seed 5**, Prompt wie in 0.53.0 → `diorama/mission06a-rohbild.png`. Retusche: zwei runde
  Pflanzkübel, die FLUX aus Büschen auf der Wiese malte (um 441,338 und 618,214 bei
  1024 × 576), mit einem Grasstück aus demselben Bild (600,118 bis 672,170) überdeckt; einen
  Brunnen hinter dem Torplatz durch den Render an derselben Stelle ersetzt (880,180 bis
  990,280; dort steht die Torburg als eigenes Bild). **Verworfen:** Seed 13 (Türmchen auf der
  Wiese, gelbes Ding auf `letzte-linie`).

Vergleich: `diorama/vorher-nachher-mission06a.jpg` (0.53.0 gegen 0.60.0).

## `map_mission07_ground` ab 0.62.0: zweiter Eingang im Norden (A-9)

02.12.2026. Ablauf wie M6a und M6b: Plan aus `mission-07.json` mit beiden Wegen, Insel
`mitte` neu, Ortsdatei unverändert (Anhöhe und Furt wie in 0.58.0), Stärke 0,3.
- **Seed 5**, Prompt wie in 0.54.0 → `diorama/mission07-rohbild.png`. Die kleinen dunklen
  Büsche auf der Wiese sind das Schilf der Ortsteile. **Retusche:** FLUX las die Anhöhe nur
  als flachen Steinring; der Sockel mit Steinwand aus dem Bild von 0.58.0 ist übernommen
  (Ausschnitt 452,318–578,418 bei 1024 px, weiche Kante 7 px), damit die Regel sichtbar bleibt.
  **Verworfen:** Seed 23 (Menschen auf der Wiese, Fels auf dem Weg).

Vergleich: `diorama/vorher-nachher-mission07.jpg` (0.58.0 gegen 0.62.0).

## `map_mission06b_ground` ab 0.61.0: Kreuzung mit Weg von Norden (A-9)

02.12.2026. Ablauf wie M6a in 0.60.0: Plan aus `mission-06b.json` mit beiden Wegen
(`plan.py` lässt Weg 1 an der ersten Berührung mit dem Hauptweg enden), Inseln wie in der
Missionsdatei (`tempel-ost` entfällt, `nord` und `kreuz-sued` neu), Ortsdatei unverändert,
Stärke 0,3.
- **Seed 5**, Prompt wie in 0.54.0 → `diorama/mission06b-rohbild.png`. Retusche: FLUX malte
  den Torplatz als leuchtende Sonnenuhr mit Strahlen; die Stelle (1024 × 576, 770,345 bis
  965,515) ist mit dem Render an derselben Stelle weich überdeckt (dort steht die Torburg
  als eigenes Bild). Seed 13 nicht mehr abgewartet (in 0.54.0 wurde die Höhle ein Gebäude).

Vergleich: `diorama/vorher-nachher-mission06b.jpg` (0.54.0 gegen 0.61.0).

## `map_mission06b_ground`, `map_mission07_ground` ab 0.54.0 (Review 2, R2-2, D-210)

30.11.2026. Ablauf und Prüfung wie M4 und M5a (Abschnitt weiter unten). Ortsteile: M6b
`ruine` 9 und `saeule` 10 im Saum (h 1,0 bis 1,8), 3 kleine Säulen auf der Wiese; M7
`saeule` 10 und `schilf` 14 im Saum, 4 Schilfbüsche auf der Wiese, `teich` 3 (keiner fand
Platz). Stärke 0,3.
- M6b: **Seed 5** → `diorama/mission06b-rohbild.png`. Prompt: `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, bright silver-blue night light with warm firelight pools, no moon, no sky, the clearing itself well lit, lush grass with small flowers, a winding packed-dirt road with grass tufts along its edges, low grassy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, dense round tree canopies around the edge, in the surrounding forest edge only: crumbling temple walls, stone fire braziers and glowing teal crystals, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
  Ein Tierchen, das FLUX ins Gras malte, ist mit einem Stück Gras daneben überdeckt.
  **Verworfen:** Seed 13 (Höhle wurde ein Gebäude), 23 (Mauer der unteren Kehre fehlt).
- M7: **Seed 5** → `diorama/mission07-rohbild.png`. Prompt: `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, eerie greenish storm light with soft mist, no moon, no sky, the clearing itself well lit, deep green mossy grass, a winding packed-dirt road with grass tufts along its edges, low grassy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, hollow swamp trees around the edge, in the surrounding forest edge only: mossy standing stones, crooked antler totems and tall reeds, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
  Drei Tierchen im Gras sind mit Grasstücken daneben überdeckt.
  **Verworfen:** Seed 13 (Hütten und Türme, runde Insel), 23 (Mauer der Anhöhe nicht grau).

Vergleich: `diorama/vorher-nachher-mission06b.jpg`, `…-mission07.jpg` (Grafik 08/09 gegen 0.54.0).

## `map_mission05b_ground`, `map_mission06a_ground` ab 0.53.0 (Review 2, R2-2, D-210)

29.11.2026. Ablauf und Prüfung wie M4 und M5a (Abschnitt darunter). Ortsteile: M5b
`ruine` 9 und `saeule` 9 im Saum (h 0,9 bis 1,7), je 3 klein auf der Wiese; M6a `pilz`
12 im Saum (türkis, h 1,0 bis 1,8), 4 klein auf der Wiese, `teich` (gesetzt wurde einer).
Stärke 0,3.
- M5b: **Seed 13** → `diorama/mission05b-rohbild.png`. Prompt: `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, cool silver evening light, lush grass with small flowers, a winding packed-dirt road with grass tufts along its edges, low grassy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, round leafy forest trees around the edge with soft shadows, in the surrounding forest edge only: broken stone archways overgrown with ivy, column stumps and carved rubble, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
  Zwei Figuren, die FLUX auf den Weg malte, sind mit Wegstücken aus derselben Zeile überdeckt
  (1024 × 576 bei 622,190 und 388,194, je 55 bzw. 45 px daneben).
  **Verworfen:** Seed 5 (Vorderkante von Innenhof und Brücke-Süd ohne Mauer), 23 (Innenhof
  oben offen).
- M6a: **Seed 5** → `diorama/mission06a-rohbild.png`. Prompt: `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, bright cool blue-green night light with soft mist, no moon, no sky, the clearing itself well lit, deep green mossy grass, a winding packed-dirt road with grass tufts along its edges, low grassy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, twisted mangrove trees and weeping willows around the edge, in the surrounding forest edge only: glowing teal mushrooms and dark bog pools, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
  **Verworfen:** Seed 17 (Figuren auf dem Weg), 23 (Gras gelb, Tümpel wird Rasenfleck).

Vergleich: `diorama/vorher-nachher-mission05b.jpg`, `…-mission06a.jpg` (Grafik 07/08 gegen 0.53.0).

## `map_mission03_ground` (neu), `map_mission04_ground`, `map_mission05a_ground` ab 0.52.0: Ortsteile in 3D (Review 2, R2-2, D-210)

29.11.2026. Ablauf wie M2 und M3 in 0.51.0 (Abschnitt darunter), mit zwei Neuerungen im Plan
(`tools/kampfplatz-3d/README.md`):

- **`ortsteile`:** Bei Stärke 0,3 bleiben Mauern und Inseln heil, aber FLUX malt die Deko des
  Orts kaum. Was den Ort ausmacht, steht deshalb schon als 3D-Teil im Diorama: M3 große Pilze
  (14 im Waldsaum, 5 klein auf der Wiese), M4 zerfallene Mauern und Säulen (8 und 8 im Saum,
  je 3 auf der Wiese), M5a Tümpel und Schilf (5 Tümpel, 16 Schilfbüsche im Saum, 5 auf der
  Wiese). Ein erster Versuch in halber Größe ging im Bild unter.
- **`grastoene` (M4):** `[0,84, 1,0, 1,12]` auf das Gras; das warme Licht des späten
  Nachmittags machte es sonst gelb wie ein Stoppelfeld.

Übermalen mit **Stärke 0,3**, Prompt aus der Ortsdatei:
- M3: **Seed 17** (Prompt wie in 0.51.0) → `diorama/mission03-rohbild.png`. Die Pilze bleiben
  und die Torburg steht. **Verworfen:** Seed 5 (zwei Inseln verschmolzen).
- M4: **Seed 23** → `diorama/mission04-rohbild.png`. Prompt: `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, warm golden late afternoon light, lush deep green meadow with small flowers, fresh green grass despite the warm light, a winding packed-dirt road with grass tufts along its edges, low green grassy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, round leafy forest trees around the edge with long soft shadows, in the surrounding forest edge only: crumbling grey stone ruin walls and fallen mossy pillars, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
  Ruinen und Säulen malt FLUX als graue Blöcke und Felsen. **Verworfen:** Seed 5 (bräunliche
  Mauern), 7 (mittlere Insel zerfällt, Figuren auf dem Weg), 13 (Höhle wird eine Hütte),
  19 (zwei Inseln verschmolzen), 29 (mittlere Insel zu kurz).
- M5a: **Seed 5** → `diorama/mission05a-rohbild.png`. Prompt: `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, soft greenish dusk light, olive mossy marsh grass, a winding packed-dirt road with grass tufts along its edges, low grassy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, gnarled swamp trees around the edge with soft shadows, in the surrounding forest edge only: reeds, cattails and small dark bog ponds with lily pads, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
  FLUX schrieb trotz „no text“ zwei Buchstaben über die mittlere Insel; die Stelle ist mit
  einem ruhigen Grasstück aus demselben Bild (1024 × 576, Ausschnitt 228,462 bis 325,511)
  weich überdeckt. **Verworfen:** Seed 7 (mittlere Insel verrutscht), 17 (Tümpel werden Fels,
  Torburg fehlt), 23 (Inselmauern offen).

Jede Fassung geprüft wie `test_bild_zeigt_die_inseln_als_grashuegel` (Mitte Gras,
Vorderkante dunkel und grau) und mit Auge auf verschmolzene oder offene Inseln.
Hochrechnen und Atlas wie unten. Vergleich: `diorama/vorher-nachher-mission03.jpg` (0.51.0
gegen 0.52.0), `…-mission04.jpg`, `…-mission05a.jpg` (Grafik 06/07 gegen 0.52.0).

## `map_mission02_ground`, `map_mission03_ground` ab 0.51.0: Diorama wie Mission 1 (Review 2, R2-2, D-210)

29.11.2026, [Review 2](../../docs/konzepte/aaa-review-2-gesamtstand.md), Karte S38 „Bildstand
wie Mission 1“. Ablauf genau wie Mission 1 ab 0.47.0 (Grashügel, Torburg, Weg ins Tor), je
Mission eine eigene Ortsdatei `tools/kampfplatz-3d/orte/mission-02.json` (Zufall 11, Licht
245,245,225) und `mission-03.json` (Zufall 13, Licht 225,240,232, dunklerer Wald, rote,
orange und türkise Blüten). Bauinseln aus `map.zones` der Missionsdatei, vorher im
Balance-Labor gelegt.

1. **Plan und Render:** `plan.py mission-0N.json orte/mission-0N.json <ordner> 64`,
   `diorama.py <ordner> render.png 24` → `diorama/mission0N-render.jpg`.
2. **Übermalen:** Render auf 1024 × 576, `INIT=init.png VERSCHIEBUNG=0.5 erzeugen.sh`, Prompt
   von Mission 1 mit eigenem Licht und Ort, Deko „in the surrounding forest edge only“:
   - M2: **Seed 5, Stärke 0,4** → `diorama/mission02-rohbild.png`. Prompt: `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, cool fresh morning light with golden highlights, lush fresh green meadow with small flowers, a winding packed-dirt road with grass tufts along its edges, low grassy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, round leafy forest trees around the edge with soft shadows, in the surrounding forest edge only: a timber framed dwarven mine shaft entrance, an ore cart and stacked logs, small bushes, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
     Beobachtet: FLUX malt die Höhle als Stollen mit Bretterdach und die Mauerstücke der
     Torburg als Fels; beides passt zur Zwergenmine, also behalten.
   - M3: **Seed 17, Stärke 0,3** → `diorama/mission03-rohbild.png`. Prompt: `hand-painted mobile strategy game battlefield seen from above at a 40 degree angle, stylized 3D, soft diffused light with a gentle teal tint, deep green mossy meadow with clover, a winding packed-dirt road with grass tufts along its edges, low grassy hills as building plots framed by dry stone walls of grey field stones, a cobbled forecourt at the end of the road, short grey castle walls with round towers with blue slate roofs leading into the forest at the right, dense round enchanted forest trees around the edge with soft shadows, in the surrounding forest edge only: giant red toadstools, glowing teal mushrooms and ferns, a cave entrance of mossy boulders at the left, rich painterly textures, high detail, even lighting, no glow, no light rays, no text, no characters`.
     **Verworfen:** Seed 5 (Figuren auf dem Weg, Mauer der letzten Linie fehlt), Seed 7
     (Mauer der letzten Linie fehlt), Seed 11 (Pilzwiese ohne Mauer, eckig verzogen), Seed 13
     mit Stärke 0,3 (Torburg wird ein blaues Haus). Geprüft je Insel wie der Test
     `test_bild_zeigt_die_inseln_als_grashuegel`: Mitte Gras, Vorderkante dunkel und grau.
     Die großen Pilze aus Grafik 06 malt FLUX bei dieser Stärke nicht; seit 0.52.0 stehen
     sie deshalb als 3D-Teile im Plan (Abschnitt darüber), M3 bis 0.51.0 ohne Pilze.
3. **Hochrechnen und Atlas:** `hochskalieren.sh rohbild gross.png 3096x1677`,
   `atlas.py gross.png map_mission0N_ground 24x13 voll _ App/Assets.xcassets/Maps`.

Vergleich: `diorama/vorher-nachher-mission02.jpg`, `…-mission03.jpg`. Die Fassung darunter
(Grafik 06) galt bis 0.50.0.

## `map_mission02_ground`, `map_mission03_ground`, `map_mission04_ground` (Grafik 06, M2 und M3 bis 0.50.0)

01.11.2026, [Konzept](../../docs/konzepte/grafik-06-kampfplaetze-m2-m4.md). Gleicher
Weg wie Mission 1, dieselben Teile aus `region01/` (Bäume, Höhle, Gras, Weg, wie oben
zerlegt und umgefärbt), dazu je Mission Deko im Waldrand und ein eigener Lichtton.
Weggeometrie: M2 aus `mission-02.json` (Thread „Mission 2 mit Zwergenbank"), M3 und M4
aus `wegvorschlaege/` (D-081).

1. **Deko-Blätter** (FLUX.1-schnell, Seed 31, 768 × 768, Stil-Teil wie bei `region01`),
   zerlegt mit `zerlegen.py`:
   - `kampfplaetze/blatt-zwerge.jpg` (M2, 7 Teile): `sprite sheet of six separate dwarven mining props, a wooden mine shaft entrance framed with heavy timber beams in a rocky mound, a small iron ore mine cart on a short rail piece, a stack of chopped logs, a pile of grey rocks with glittering gold ore, a wooden barrel, a crate with pickaxes, each isolated and evenly spaced on a plain white background, <Stil>, no characters, no text`
   - `kampfplaetze/blatt-pilze.jpg` (M3, 6 Teile): `sprite sheet of six separate fantasy forest floor props, a cluster of giant red and orange toadstool mushrooms, a cluster of glowing teal mushrooms, a mossy boulder, a large fern bush, a fallen mossy log, a ring of small brown mushrooms, each isolated and evenly spaced on a plain white background, <Stil>, no characters, no text`
   - M4: `region01/blatt-ruinen.jpg` (7 Teile), dieselben Ruinen wie auf der Kampagnenkarte.
2. **Collage:** `DEKO=<teile> DEKO_ANZAHL=<n> LICHT=<r,g,b> kampfplatz.py <weg.json> <teile> aus.png 130 4x2`
   — M2: 9 Teile, `245,245,225` (Morgen); M3: 10, `225,240,232` (gedämpft, leicht
   türkis); M4: 8, `255,226,190` (später Nachmittag). Das größte Teil (Stollen,
   große Mauer) steht genau einmal, oben, weit weg von der Höhle. Auf 1024 × 576
   verkleinert.
3. **Übermalen:** `INIT=<collage> STAERKE=0.4 VERSCHIEBUNG=0.5 erzeugen.sh aus 5 "<prompt>" 1024x576`.
   Gemeinsamer Teil: `mobile strategy game battlefield seen from directly above, stylized 3D cartoon render, hand-painted textures, vibrant saturated colors, a winding packed brown dirt path with small pebbles and grass tufts along its edges, a dark rocky goblin cave entrance on the left, highly detailed, no buildings in the clearing, no characters, no text, no letters, full bleed`, dahinter je Mission:
   - M2: `a sunny morning forest clearing at the edge of an old dwarven mine, a timber framed mine shaft entrance, an ore cart and stacked logs among the dense round tree canopies, lush fresh green grass with small flowers, cool fresh morning light from top left with golden highlights, soft tree shadows`
   - M3: `a mossy clearing deep in an enchanted forest, giant red toadstools and glowing teal mushrooms, ferns and mossy boulders among the dense round tree canopies, deep green mossy grass with clover, soft diffused afternoon light with a gentle teal tint, soft tree shadows`
   - M4: `a forest clearing at the edge of ancient crumbling grey stone ruins, broken mossy walls and fallen pillars among the dense round tree canopies, lush grass with small flowers, warm golden late afternoon light from top left, long soft tree shadows`
   **Verworfen:** ein erster Durchgang mit Stärke 0,4 und langen Ortsprompts
   (`a sunny morning forest clearing at the edge of an old dwarven mine, …`): Die runden
   Baumkronen wurden Farn, die Höhle eine Lore. Gilt jetzt der Prompt von Mission 1 mit
   angehängtem Ort, Stärke 0,3. Auch dann verwischt die Höhle, deshalb Schritt 5.
4. **Hochrechnen:** `hochskalieren.sh rohbild gross.png 3096x1677`.
5. **Ebene auflegen:** `ebene.py gross.png <collage>-ebene.png fertig.png` (Höhle und Deko
   aus der Collage obenauf, weicher Schatten).
6. **Nachbessern:** M2 `retusche.py fertig.png aus.png "1370,615,1470,720:1240,615"
   "1070,695,1165,790:1170,695" "2545,1290,2640,1385:2440,1290"` (drei große Kiesel im
   Feld); M3 zweimal `ausgleichen.py fertig.png aus.png 8.2,1.4,12.6,6.6` (dunkler Fleck).
7. **Atlas:** `atlas.py aus map_missionNN_ground 24x13 voll _ App/Assets.xcassets/Maps`.
   Collagen und Rohbilder liegen unter `kampfplaetze/` (`missionNN-collage.jpg`,
   `missionNN-rohbild.jpg`).

## `map_mission05a_ground`, `map_mission05b_ground` (Grafik 07)

03.11.2026, [Konzept](../../docs/konzepte/grafik-07-kampfplaetze-m5.md). Ablauf wie Grafik 06,
dieselben Teile aus `region01/` (Bäume, Höhle, Gras, Weg wie oben zerlegt und umgefärbt).
Weggeometrie M5a aus `mission-05a.json` (= `wegvorschlaege/mission-05a.json`), M5b aus
`wegvorschlaege/mission-05b.json` (D-081).

1. **Deko-Blätter** (FLUX.1-schnell, 768 × 768, Stil-Teil wie bei `region01`), zerlegt mit `zerlegen.py`:
   - `kampfplaetze/blatt-sumpf.jpg` (M5a, Seed 41, 6 Teile; Schilf und Rohrkolben fielen beim Zerlegen weg): `sprite sheet of six separate fantasy swamp props, a clump of tall green reeds and cattails, a small dark murky bog pond with lily pads, a gnarled dead tree with twisted bare branches, a rotting mossy tree stump, a crooked wooden post with a glowing green lantern, a cluster of swamp roots with hanging moss, each isolated and evenly spaced on a plain white background, <Stil>, no characters, no text`. Beim hohlen Stumpf den weißen Bodenrest (heller als 200, kaum Farbe) durchsichtig gemacht.
   - `kampfplaetze/blatt-ruinenhof.jpg` (M5b, Seed 42, 7 Teile, davon 6 genutzt): `sprite sheet of six separate ancient temple ruin props, a broken stone archway overgrown with ivy, a toppled weathered stone statue of a knight, a cracked round stone fountain basin, a cluster of broken column stumps, a pile of carved stone rubble, a tall crumbling stone obelisk with moss, each isolated and evenly spaced on a plain white background, <Stil>, no characters, no text`. Die Ritterstatue ist weggelassen (las sich wie eine Figur), beim Torbogen die halb durchsichtigen Efeuränder deckend gesetzt (Alpha > 40 → 255).
2. **Gras M5a:** `gras.png` im Teile-Ordner umgefärbt (HSV: Blütenpunkte Sättigung × 0,4 und Helligkeit × 0,75, dann Farbton −6, Sättigung × 0,8, Helligkeit × 0,88): olives Moorgras statt Blumenwiese.
3. **Collage:** `DEKO=<teile> DEKO_ANZAHL=<n> DEKO_BREITE=<a,b> LICHT=<r,g,b> kampfplatz.py <weg.json> <teile> aus.png 130 4x2`
   — M5a: 18, `2.4,3.2`, `215,235,205` (grünliche Dämmerung); M5b: 14, `2.2,3.0`, `225,222,245`
   (kühles Abendlicht). Auf 1024 × 576 verkleinert (`kampfplaetze/mission05X-collage.jpg`).
   **Verworfen:** die erste Collage mit Deko nach Breite bemessen: Tote Bäume ragten aus dem
   unteren Rand über Bauzellen. Seitdem zählt die längere Seite.
4. **Übermalen:** `INIT=<collage> STAERKE=0.3 VERSCHIEBUNG=0.5 erzeugen.sh aus 5 "<Gemeinsamer Teil wie Grafik 06>, <Ort>" 1024x576`:
   - M5a: `a damp mossy clearing on an island in a misty forest swamp, gnarled dead trees, rotting stumps, reeds and small murky bog ponds with lily pads among the dense round tree canopies, deep olive green mossy grass, cool greenish dusk light with soft mist, soft tree shadows`
   - M5b: `a grassy courtyard inside ancient overgrown temple ruins, broken stone archways, fallen pillars and carved rubble among the dense round tree canopies, lush grass with small flowers, cool silver evening light with a soft violet tint, long soft shadows`
   FLUX macht aus den Baumkronen hier große Blätter; im Sumpf passt das und bleibt. Den Weg in
   M5b malt es mit abgeschrägten, hellen Kanten wie Steinplatten, passend zum Ruinenhof.
5. **Hochrechnen** (`hochskalieren.sh … 3096x1677`), **Ebene auflegen** (`ebene.py`).
6. **Nachbessern:** M5a `RAND=20 retusche.py fertig.png aus.png "1510,920,1770,1100:1945,640"
   "1440,440,1660,670:1960,700" "1630,810,1750,910:1960,950"` (Seerosen und zwei Pfützen im
   Feld, sie hätten wie unbebaubar gewirkt). Ein Ausgleich mit `ausgleichen.py` wurde verworfen,
   er färbte die Mittelbahn gelblicher als das übrige Gras. M5b `RAND=16 retusche.py …
   "1410,460,1550,590:1640,700" "1360,600,1490,730:1640,850"` (zwei Steine im Becken).
7. **Atlas:** `atlas.py aus map_mission05X_ground 24x13 voll _ App/Assets.xcassets/Maps`.

## `map_mission06a_ground`, `map_mission06b_ground` (Grafik 08)

03.11.2026, [Konzept](../../docs/konzepte/grafik-08-kampfplaetze-m6.md). Ablauf und Teile wie
Grafik 07 (M6a mit dem olivgrünen Moorgras aus Schritt 2 dort, M6b mit dem Gras aus `region01`).
Wege aus `mission-06a.json` und `mission-06b.json` (= `wegvorschlaege/`).

1. **Deko-Blätter** (FLUX.1-schnell, 768 × 768, Stil-Teil wie bei `region01`), zerlegt mit `zerlegen.py`:
   - `kampfplaetze/blatt-moor.jpg` (M6a, Seed 51, 7 Teile, 6 genutzt): `sprite sheet of six separate fantasy deep bog props, a twisted mangrove tree with arching roots, a cluster of glowing blue bioluminescent mushrooms, a half sunken mossy stone head statue, a hollow fallen log covered in moss, a dark bog pool with floating glowing lily pads, a tall weeping willow tree with drooping branches, each isolated and evenly spaced on a plain white background, <Stil>, no characters, no text`. Der „Steinkopf“ kam als leeres Steintor und ist weggelassen.
   - `kampfplaetze/blatt-tempel.jpg` (M6b, Seed 52, 6 Teile, 5 genutzt): `sprite sheet of six separate ancient temple ruin props, a cluster of glowing teal magic crystals growing from rocks, a stone fire brazier with burning flames, a collapsed temple wall with a carved relief, a broken flight of mossy stone stairs, an overgrown stone altar, a tall cracked stone pillar with ivy, each isolated and evenly spaced on a plain white background, <Stil>, no characters, no text`. Die zweite, flache Treppe ist weggelassen (weißer Bodenrest). Bei allen Teilen wurden fast weiße, kaum farbige Pixel durchsichtig gemacht: zuerst heller als 200 und Spanne unter 25, bei vier Teilen zusätzlich heller als 175 und Spanne unter 14.
2. **Collage:** M6a 18 Teile, `DEKO_BREITE=2.4,3.2`, `LICHT=195,215,228` (kühle Nacht); M6b 14,
   `2.2,3.0`, `205,212,238` (Mondlicht). Auf 1024 × 576 verkleinert (`kampfplaetze/mission06X-collage.jpg`).
3. **Übermalen** (`STAERKE=0.3 VERSCHIEBUNG=0.5`, gemeinsamer Teil wie Grafik 06):
   - M6a, Seed 7: `a mossy clearing deep in a misty bog at night, twisted mangrove trees with arching roots, weeping willows, hollow mossy logs, glowing teal mushrooms and dark bog pools with glowing lily pads among the dense round tree canopies, deep green mossy grass, bright cool blue-green night light with soft mist, no moon, no sky, the clearing itself well lit, soft tree shadows`.
     **Verworfen:** Seed 5 mit „moonlit bog … moonlight“. FLUX malte einen Vollmond als
     Scheibe an den Ausgang. Seitdem steht im Prompt „night light, no moon, no sky“.
   - M6b, Seed 5: `a grassy temple square deep inside ancient overgrown temple ruins at night, crumbling walls with carved reliefs, broken stone stairs, ivy covered pillars, stone fire braziers with warm flames and glowing teal magic crystals among the dense round tree canopies, lush grass with small flowers, bright silver-blue moonlight with warm firelight pools and teal crystal glow, the square itself well lit, long soft shadows`
4. **Hochrechnen** (`hochskalieren.sh … 3096x1677`), **Ebene auflegen** (`ebene.py`).
5. **Nachbessern:** M6b `RAND=16 retusche.py fertig.png aus.png "1030,670,1190,840:1450,670"`.
   Dort stand eine kleine Figur auf dem Weg, die wie ein Gegner gewirkt hätte. M6a ohne Nachbessern.
6. **Atlas:** `atlas.py aus map_mission06X_ground 24x13 voll _ App/Assets.xcassets/Maps`.

## `map_mission07_ground` (Grafik 09, Bosslichtung)

08.11.2026, [Konzept](../../docs/konzepte/grafik-09-bosslichtung-m7.md). Ablauf wie Grafik 08,
Moorgras aus Grafik 07, Weg aus `mission-07.json` (= `wegvorschlaege/mission-07.json`).

1. **Deko-Blatt** `kampfplaetze/blatt-bosslichtung.jpg` (Seed 61, 768 × 768, 11 Teile, 8 genutzt): `sprite sheet of six separate fantasy bog king lair props, a huge ancient hollow swamp tree with a gnarled root throne, a ring of mossy standing stones, a crooked wooden totem pole with antlers and hanging moss, a dark bubbling mud pool, a pile of old bones and a rusty crown half sunk in moss, a cluster of tall glowing green reeds, each isolated and evenly spaced on a plain white background, <Stil>, no characters, no text`. Weggelassen sind der Stab mit Krone (las sich wie eine Waffe), das Holzkreuz und das flach liegende Geweih.
2. **Collage:** 16 Teile, `DEKO_BREITE=2.4,3.2`, `LICHT=205,225,208`.
3. **Übermalen** (Seed 7, `STAERKE=0.3 VERSCHIEBUNG=0.5`, gemeinsamer Teil wie Grafik 06): `an empty open mossy clearing in a bog king's realm, in the surrounding forest edge only: hollow swamp trees, mossy standing stones, crooked antler totems, bubbling mud pools and tall reeds among the dense round tree canopies, deep green mossy grass, eerie greenish storm light with soft mist, no moon, no sky, the clearing itself well lit, soft tree shadows, the clearing is plain open grass with nothing on it`.
   **Verworfen:** Seed 5 mit „a wide open mossy clearing at the heart of a bog king's realm, a huge ancient hollow swamp tree …“. FLUX setzte einen riesigen toten Baum mitten auf die Lichtung, also auf Bauzellen, und malte trotz „no moon“ eine Mondscheibe an den Ausgang. Erst „empty“, „in the surrounding forest edge only“ und „plain open grass with nothing on it“ hielten die Lichtung frei.
4. **Hochrechnen**, **Ebene auflegen** wie oben.
5. **Nachbessern:** `RAND=16 retusche.py fertig.png aus.png "1465,455,1650,625:1700,700"` (ein großer Stein auf der Lichtung).
6. **Atlas:** `atlas.py aus map_mission07_ground 24x13 voll _ App/Assets.xcassets/Maps`.
