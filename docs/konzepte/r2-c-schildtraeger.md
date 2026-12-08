# Konzept R2-C: Schildträger und Mission 2-4 „Runentor“

Status: Gegnerart **[ENTSCHIEDEN]** (Karte S47, D-342), Regeln aus dem Region-2-Konzept (2.3, 4.3),
Umsetzung D-390 bis D-399 [gilt] · Stand 08.12.2026 · Version 0.71.0 · Grundlage:
[Region 2 und Weltkarte](region-2-und-weltkarte.md), [R2-B Teil 3](r2-b-eisengipfel-teil-3.md),
[A-3 Figuren](a-3-figuren-vollstaendig.md).

## Ziel

Der Schildträger ist der Beschützer der Region: ein gedrungener Eiskobold mit einem Schild aus
Gletschereis. Was ihn von vorn trifft, prallt größtenteils ab, und wer dicht hinter ihm läuft, ist
mitgeschützt. Er fragt nach dem **Ort** eines Turms, nicht nach seiner Stärke: Türme seitlich am Weg
und hinter einer Kehre treffen ihn voll, ein Turm am Wegende nur schwach. Der Blitz springt hinter
den Schild. Das passt zur Bauinsel-Welt (D-141) und zur Säule „Kombination statt Zahl“.

## Umfang

- Neue Gegnerart `shieldBearer` mit `EnemyConfig.shield { frontArc, frontScale, coverRange }`.
- Trefferrichtung in der Simulation: aus der Lage der Quelle (Turm, beim Kettenblitz der vorige
  Sprung) und der Laufrichtung des Gegners an seiner Stelle des Wegs.
- Mission 2-4 „Runentor“ vor dem Mineneingang, Knoten 2-4 mit Neuheit `shieldBearer`
  („Neu: Schildträger“).
- Darstellung: gemaltes Standbild wie der Schattenflieger (A-3-Figur folgt), Abprall als Effekt
  und Klang, Text im Wellenzettel.
- Nicht: Lawine und Stollen (R2-D), Frostwyrm (R2-E).

## Regeln

| Nr. | Regel | Warum |
|---|---|---|
| D-390 | **Schildträger** (`shieldBearer`): Bodengegner, mittleres Leben, langsam, kostet ein Leben. Werte in der Missionsdatei. | Region-2-Konzept 2.3. |
| D-391 | **Treffer von vorn**: Liegt die Quelle im Winkel von höchstens `frontArc` (60°) zur Laufrichtung, macht der Treffer `frontScale` (0,25) des Schadens. Von der Seite und von hinten voll. Gemessen wird ab der Mitte des Gegners. | Ein Winkel ist im Bild lesbar: Wer frontal auf den Schild schießt, sieht Funken. |
| D-392 | **Deckung**: Ein Bodengegner auf demselben Weg, der höchstens `coverRange` (1 Feld) hinter einem lebenden Schildträger läuft, bekommt von vorn denselben Schutz. Flieger nie, andere Schildträger schützen sich nicht gegenseitig doppelt (kein Stapeln). | Konzept 2.3: „Gegner direkt hinter ihm sind geschützt“. Ohne Stapeln bleibt eine Kolonne schlagbar. |
| D-393 | **Quelle**: Wach- und Sporenturm schießen aus der Mitte ihrer Zelle; der erste Blitz aus dem Turm, jeder weitere Sprung aus dem vorigen Gegner. Ein Sprung von hinten ist also voll. Steinregen und Mondmal kommen von oben und sind immer voll. | Region-2-Konzept: „Blitz springt hinter den Schild“, Fähigkeit von oben. |
| D-394 | **Schild zuerst**: Der Schild teilt den Schaden vor der Rüstung, Verwundbarkeit (Mondmal, Fäulnis) danach wie bisher. | Eine Reihenfolge, eine Stelle in `strike`. |
| D-395 | **Mission 2-4 Runentor**: Der Weg fällt vom Eingang in einen Kessel, läuft lang unter der Hangkante entlang, steigt in einer Kehre und biegt auf das Torfeld. Sechs Inseln: Eingang, Kessel, Hangkante und Graben beidseits der langen Geraden, Runenstein oben, Torfeld am Ende. Schildträger ab Welle 3 jeweils vorn, Plünderer 1,5 s dahinter (Deckung); Flieger und Schneewehe als Bekanntes. Elf Wellen, kein Boss. Keine Klippe. | Lange Gerade mit Inseln beidseits: Wer seitlich trifft, trifft voll. Gemessen: Plünderer (1,0 Felder/s) überholen den Träger (0,7) bald; frontal am Schild landet vor allem, wer am Eingang auf ihn schießt. |
| D-396 | **Abprall sichtbar**: Ereignis `shieldDeflected(id:)` nach `enemyDamaged`; Funken am Schild und ein heller Klang. Der Zettel der Wellenvorschau nennt Schildträger. | Lesbarkeit (E3): Der Spieler muss sehen, warum der Turm wenig macht. |
| D-397 | **Neuheit `shieldBearer`**: „Neu: Schildträger“ auf Tafel und Knoten. | Wie `flyers` (D-381). |
| D-398 | **Labor 2-4**: Zielreserve 1,24 nach der Kurve, Menschenbot 0,5; jede Monokultur verliert. Prüfung im Kerntest: Derselbe Bot (Zwerge, „Mix mit freier Wahl“) hat ohne Schild mehr als 0,05 Reserve mehr als mit. Gemessen: Ein Vergleich „alle frontal gegen alle seitlich“ unterscheidet kaum, weil Türme mit Ziel „erster“ meist den schon vorbeigelaufenen Gegner von hinten treffen. | Der Schild muss die Mission spürbar schwerer machen; die Lage wirkt über die Zielwahl („letzter“ trifft frontal). |
| D-399 | **Figur**: zuerst ein gemaltes Standbild (FLUX, freigestellt, Atlas `enemy_shieldBearer`) wie der Schattenflieger; die Figur spiegelt sich mit der Laufrichtung, der Schild zeigt also nach vorn. Die 3D-Figur nach A-3 folgt mit der Figurenrunde für Region 2. | Spielbar zuerst; der Schild zeigt in Laufrichtung, das Bild lügt nicht. |

## Architektur

- Kern: `EnemyKind.shieldBearer`, `EnemyConfig.shield: ShieldConfig?` (`frontArc` in Grad,
  `frontScale` 0 bis 1, `coverRange` ≥ 0). `ConfigValidation` prüft die Bereiche.
- `PathGeometry`: Laufrichtung an einer Weglänge (Einheitsvektor des Wegstücks); gibt es schon für
  die Blickrichtung der Figuren (A-1) und wird in den Kern geholt, nicht verdoppelt.
- `Simulation.damage(... from: Point?)`: Vor `strike` berechnet `shieldScale(for:from:)` den Faktor
  (1 ohne Schild, sonst `frontScale`). Quelle nil (Fähigkeit) heißt voll. Eine Stelle, die alle
  Turmtreffer durchlaufen.
- Deckung wird je Treffer aus dem Zustand gelesen (nächster lebender Schildträger vor dem Gegner
  auf derselben Route), ohne neues Feld im Zustand; Iteration über das Array der Gegner, nie über
  Dictionary oder Set.
- Ereignis `shieldDeflected(id:)` zusätzlich nach `enemyDamaged`, wenn der Faktor kleiner 1 war; der
  verringerte Schaden steht im Ereignis `enemyDamaged`, damit Zahlen und Bilanz stimmen.
- App: Figur, Effekt am Ereignis (FxDirector), Klang (AudioDirector), Texte in `BattleTexts`.
- Fehlt `shield`, bleibt alles wie bisher; alte Missionen und Prüfsummen bleiben gleich.

## Sicherheit

Nur Daten aus dem App-Bündel, beim Laden geprüft. Kein Netz zur Laufzeit; die Figur entsteht vorher
im Werkzeug (A-3, eigene Vorlage).

## Testplan

- Kern (`ShieldBearerTests`): Treffer von vorn × `frontScale`, von der Seite und hinten voll; Grenze
  bei genau `frontArc`; Deckung bis `coverRange`, nicht weiter, nicht für Flieger, kein Stapeln;
  Kettenblitz von hinten voll; Steinregen voll; Reihenfolge Rüstung vor Verwundbarkeit; Prüfungen.
- `RunegateTests`: 2-4 lädt, Schildträger ab Welle 3 vorn, Plünderer dahinter, der Schild macht die
  Mission schwerer (D-398), Blitz allein verliert.
- App: Texte, Ereignis führt zu Effekt und Klang, Bodenbild und Licht für 2-4.
- E2E (`ShieldBearerE2ETests`): 2-4 ab der ersten Schildträgerwelle, drei Wachtürme am Eingang,
  Effektzähler `deflects` steigt.
- art-check: Figur im Vertrag, Maßstab, Kampfplatz 2-4.
