# Figuren und Türme: Konzeptblätter

Status: **[VORSCHLAG]** · Stil nach D-016, Farben nach
[art-direction.md](art-direction.md#farbwelt). Jede Figur wird erst hier
beschrieben, dann gemalt. Prompt, Seed und verworfene Fassungen stehen in
`art/<bereich>/ENTSTEHUNG.md`.

Ein Blatt nennt: Rolle im Spiel, Persönlichkeit in einem Satz, Silhouette (was
man einfarbig erkennt), Farben, Bewegung in der Szene und was das Bild
**nicht** zeigen darf.

## Türme (MVP)

### Wachturm `tower_watch`
- **Rolle:** zuverlässiger Einzelschaden, der „Grundturm".
- **Persönlichkeit:** solide, ein bisschen stolz auf sich.
- **Silhouette:** runder Steinturm, Holzplattform, Schütze nach dem Volk (Zwerg mit Armbrust, Elf mit Bogen), rote Fahne.
- **Farben:** Grau, warmes Holz, Rot.
- **Bewegung:** Stein steht still (D-189). Der Schütze (`tower_guard` bzw. `tower_guardElf`) dreht sich in acht
  Richtungen zum Ziel und drückt ab (D-185, D-186); der Elf steht dabei seitlich wie ein
  Bogenschütze, der Pfeil zeigt in die Blickrichtung. Der Turm selbst staucht nicht.
- **Nicht:** Kanonen, Feuer, Leuchtfarben (die gehören Blitz und Sporen).

### Blitzturm `tower_lightning`
- **Rolle:** Schaden gegen Gruppen, Kettenblitz.
- **Persönlichkeit:** nervös, knisternd, immer geladen.
- **Silhouette:** schlanker Turm mit Kupferring, schwebender Kristall oben.
- **Farben:** Schiefergrau, Kupfer, leuchtendes Blau. Funken blau, nie orange
  (Rohbild hatte orange Funken, werden umgefärbt).
- **Bewegung:** Kristall schwebt auf und ab und dreht sich langsam; leuchtet vor
  dem Schuss auf.
- **Nicht:** Grün, Feuer.

### Sporenturm `tower_spore`
- **Rolle:** Kontrolle, verlangsamt alle in Reichweite.
- **Persönlichkeit:** gemütlich, verschlafen, harmlos aussehend.
- **Silhouette:** großer Pilzhut auf dickem Stiel mit Tür, Steinsockel.
- **Farben:** Violett, Creme, leuchtendes Grün in den Flecken.
- **Bewegung:** Hut „atmet" (Squash) im Pulstakt, Sporenring breitet sich aus.
- **Nicht:** Blau, Totenköpfe, Giftsymbole (es ist Verlangsamung, kein Gift).

## Gegner (MVP)

### Plünderer `enemy_raider`
- **Rolle:** Referenzgegner, mittlere Geschwindigkeit und Zähigkeit.
- **Persönlichkeit:** gierig, frech, eher Dieb als Krieger.
- **Silhouette:** klein, Kapuze, Beutesack über der Schulter.
- **Farben:** Grünhaut, braunes Leder.
- **Bewegung:** gleichmäßiges Hüpfen, Sack schwingt nach.

### Flitzer `enemy_runner`
- **Rolle:** schnell, wenig Leben.
- **Persönlichkeit:** hektisch, übermütig.
- **Silhouette:** schmal, lange Ohren, stark vorgebeugt, wehender Schal.
- **Farben:** Orange, Rot (Warnfarbe für „schnell").
- **Bewegung:** schnelles, flaches Hüpfen, starkes Vorkippen.

### Panzerbestie `enemy_brute` (MVP optional)
- **Rolle:** langsam, sehr zäh.
- **Persönlichkeit:** stur, schwerfällig.
- **Silhouette:** breit, Hörner, Hauer, Panzerplatten.
- **Farben:** Eisen, Dunkelbraun.
- **Bewegung:** langsames, schweres Stampfen mit Bildschütteln beim Auftreten
  (sehr schwach, nur bei Nahsicht).

### Moorkönig `enemy_moorKing` (Boss, P3-4, FX 03)
- **Rolle:** Boss von Region 1: langsam, gepanzert, bei halbem Leben Schild und Ruf (D-090).
- **Persönlichkeit:** alt, schwer, mürrisch, herrscht über alles, was im Moor kriecht.
- **Silhouette:** breiter, gebückter Moortroll mit Wurzelkrone und kleinem Geweih,
  Bart, Laternenstab in der rechten, runder Rindenschild an der linken Hand.
- **Farben:** Moosgrün, Rindenbraun, Giftgrün nur an Laterne, Augen und Kronenstein.
- **Bewegung:** schweres Stapfen; hebt den Schild vor die Brust und hält ihn, solange
  er steht; ruft mit erhobenem Stab. 3D-Figur, 2,3 Felder (D-100, D-101).
- **Nicht:** Totenköpfe, Blut, Feuer, Blau.

### Schattenflieger `enemy_shadowFlyer` (Flieger, Region 2, R2-A, D-366)
- **Rolle:** fliegt eine eigene Linie über die Karte; nur Türme mit `hitsAir` treffen ihn.
- **Persönlichkeit:** neugierig, diebisch, ein Fledermaus-Kobold, der nachts Laternen stiehlt.
- **Silhouette:** breite ledrige Flügel (die Spannweite ist die Figur, nicht die Höhe), kleiner
  Rumpf, spitze Ohren, eine kleine Laterne in der Kralle.
- **Farben:** Violett-Schwarz, warmer gelber Laternenpunkt, damit er über Schnee und Fels sofort
  liest.
- **Bewegung:** setzt nie auf; langer Flügelschlag als Heben und Wiegen, Schatten blass und klein
  am Boden unter ihm (Flughöhe 0,9 Felder).
- **Darf nicht:** am Boden stehen, Füße zeigen, wie der Frostwyrm aussehen (der ist ein Drache).
- **Bild:** bis zur 3D-Figur gemaltes Standbild (FLUX, wie der Sporling in 0.42.0); seit 0.91.0
  schlägt es mit den Flügeln: acht Bilder `enemy_shadowFlyer_walk` aus dem Gemälde
  (`tools/figuren-2d/schnitt.py`, D-553). 3D-Modell: Karte S59.

### Schildträger `enemy_shieldBearer` (Beschützer, Region 2, R2-C, D-399)
- **Rolle:** Treffer von vorn prallen größtenteils am Schild ab, wer dicht hinter ihm läuft, ist
  mitgeschützt; von der Seite und von hinten trifft alles.
- **Persönlichkeit:** stur, gutmütig, ein Eiskobold, der seine Kolonne wie eine Glucke anführt.
- **Silhouette:** gedrungen und breit, ein runder Eisschild vor Bauch und Brust ist die halbe Figur,
  das Gesicht schaut über den Rand, kurze Beine darunter.
- **Farben:** Gletscherblau mit weißem Pelz und Bart, Frostblumen im Schild; dunkler als der Schnee,
  damit er auf dem Boden liest.
- **Bewegung:** schweres Stapfen hinter dem Schild; bei jedem Abprall sprühen helle Funken vorn am
  Schild.
- **Darf nicht:** den Schild seitlich oder auf dem Rücken tragen (das Bild lügt sonst über die Regel),
  Waffen schwingen, Schrift oder Rune auf dem Schild.
- **Bild:** bis zur 3D-Figur gemaltes Standbild in Dreiviertelansicht von vorn, Schild mittig, damit
  er in jede Laufrichtung vorn liegt; seit 0.91.0 marschiert es: acht Bilder
  `enemy_shieldBearer_walk`, Beine heben sich abwechselnd unter dem Schild (D-554).

## Gehen auf dem Boden (G-1, 0.91.0)

Für alle Läufer: Der Standfuß steht, solange er steht; das Schwungbein beugt im Knie; keine
Figur sinkt ein oder hebt als Ganzes ab (Ausnahme: kurze Flugphase von Flitzer und Sporling).
Unter jedem Läufer ein Kontaktschatten. Wie weit eine Figur je Schritt kommt, misst die
Grafikkette; der Takt je Art steht in `App/Battle/gangarten.json`
([Konzept G-1](../konzepte/g-1-gegner-natuerlich-bewegen.md)).

## Festung `fortress`
- Seit 0.11.1 eine Zwergenfeste mit zwei Ecktürmen, Fackeln und Bannern, im Stil
  der Türme ([Grafik 05](../konzepte/grafik-05-kampfplatz.md)); vorher ein Torhaus
  aus Stein und dunklem Holz. Steht im rechten Rand am Wegende, verdeckt keine
  Bauzelle. Bebt bei `enemyLeaked`.

## Spätere Phasen: nur Konzept, nicht im Spiel

Nach dem Scope-Verbot werden diese Figuren nicht gebaut, bis Steffen die
Phase freigibt. Konzeptbilder helfen aber, früh zu sehen, ob alles zusammen
eine Welt ergibt. Sie liegen unter `art/konzept/`, nie im Atlas.

| Figur | Phase | Idee für das Bild |
|---|---|---|
| Zwergenbank | 2 | gedrungenes Steinhaus mit Goldkessel und Kran, Zwerg mit Lupe am Tresen; Farben Stein, Messing, warmes Gold (keine Münzen mit Währungszeichen) |
| Schattenflieger | später | Fledermaus-Kobold mit Laterne; Violett-Schwarz, damit er sich vom Boden abhebt |
| Völker | ✓ 0.11.1 | drei Porträts je Volk für den Avatar-Aufbau, Herkunft in `art/avatar/ENTSTEHUNG.md` |
