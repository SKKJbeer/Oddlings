# A-3 Rest: Figuren im Zielmaßstab (0.64.0)

Stand 02.12.2026 · D-280 bis D-282 · Rest von Paket A-3 des [AAA-Schnitts](aaa-review.md)
(Befund G4 „Kein gemeinsamer Maßstab“) · Zielmaßstab D-166
([A-4](a-4-diorama-mission-1.md#maßstab-d-166), `massstab` in `art/asset-vertrag.json`)
· Vorgänger [A-3 Figuren vollständig](a-3-figuren-vollstaendig.md).

## Ziel

Alle Gegner stehen im selben Maßstab auf der Karte: Die Panzerbestie ist sichtbar schwerer
als ein Plünderer, der Flitzer kleiner, der Pilzbalg ein dicker Brocken, der Sporling ein
Winzling, und niemand ist so groß wie ein Turm. Bis heute hatte jede Figur die Bildgröße
ihres Pakets. Der Zielmaßstab stand seit A-4 im Vertrag, geprüft wurde aber nur seine
Reihenfolge, nicht, ob die Bilder ihn treffen.

## Ist-Stand (gemessen 02.12.2026)

Sichtbare Höhe = höchstes Bild jeder Laufrichtung (`walk`, `walkFront`, `walkBack`),
deckende Pixel, gemittelt über die drei Richtungen, in Feldern.

| Figur | Bildseite | sichtbar | Ziel | Abweichung |
|---|---|---|---|---|
| Flitzer | 0,90 | 0,60 | 0,70 | −14 % |
| Plünderer | 0,90 | 0,75 | 0,80 | −6 % |
| Panzerbestie | 1,20 | 0,96 | 1,15 | −17 % |
| Moorkönig | 2,30 | 1,93 | 2,00 | −4 % |
| Moorhexe | 0,85 | 0,72 | 0,80 | −10 % |
| Pilzbalg | 0,80 | 0,65 | 0,85 | −24 % |
| Sporling | 0,65 | 0,54 | 0,50 | +8 % |

Am deutlichsten fällt die Panzerbestie aus der Reihe: Mit 0,96 zu 0,75 ist sie kaum größer als
der Plünderer, obwohl sie die schwerste Einheit vor dem Boss ist. Der Pilzbalg, der in drei
Sporlinge zerfällt, ist kaum größer als seine Brut.

## Umfang

- Flitzer, Panzerbestie, Moorhexe, Pilzbalg und Sporling neu ins Atlas legen, mit der
  Bildseite, die den Zielmaßstab trifft. Dieselben Modelle, Skelette, Bewegungen und
  Farbabgleiche wie bisher, nur neu gerendert (512 Pixel) und in anderer Größe eingesetzt.
- Plünderer und Moorkönig liegen im Band und bleiben unverändert.
- `art-check` misst die sichtbare Höhe jedes Gegners gegen `massstab` (D-281) und prüft, dass
  `BattleStyle.enemyHeight` der Bildseite im Vertrag entspricht.

Nicht dabei: Türme und Torburg (gemalt in A-5 und Grafik 11; Turm 1,52 zu Ziel 1,4, die
Reihenfolge stimmt), Standbilder der Gegner (nur in der Wellenvorschau), Spielregeln
(Größe ist reine Darstellung, die Simulation kennt keine Figurengröße).

## Architektur

**Messung (D-281).** Eine Funktion in `tools/art-check/check_assets.py` rechnet je Gegner mit
`massstab`-Eintrag die sichtbare Höhe wie oben und meldet eine Abweichung über 10 %. Die
10 % sind die Breite, in der eine Figur beim Laufen ohnehin schwankt (Plünderer 0,71 bis
0,78 in einer Folge).

**Umstellung (D-280).** Neue Bildseite = alte Seite × Ziel / gemessene Höhe, auf zwei
Stellen. `folge.py` setzt die Bilder mit der neuen Seite aus dem Vertrag; die Folgen einer
Figur behalten ihre gemeinsame Umrechnung (kein Pumpen beim Laufen). Die Szene liest die
Größe aus `BattleStyle.enemyHeight`; Lebensbalken, Schatten, Treffer und Sturz hängen
daran und wachsen mit.

**Eine Quelle (D-282).** Die Bildseite steht im Vertrag und in `BattleStyle.enemyHeight`;
ein Test in `art-check` hält beide gleich, wie bei der Torburg.

## Bedienentscheidungen

Keine. Wie groß die Figuren sein sollen, hat A-4 mit D-166 festgelegt; hier wird nur
umgesetzt. Die Panzerbestie und der Pilzbalg wirken danach deutlich schwerer. Wirkt eine
Figur auf dem Gerät zu groß, wird nur ihr Wert in `massstab` geändert und neu eingesetzt.

## Sicherheit

Keine App-Logik, kein Netz. Blender bleibt Werkzeug außerhalb der App. Es wird nichts
hochgeladen: Modelle und Skelette liegen im Repo.

## Testplan

- `art-check`: Maßstabsprüfung rot gesehen am heutigen Atlas (Panzerbestie, Pilzbalg),
  danach grün; `enemyHeight` gleich der Bildseite (rot gesehen mit falschem Wert).
- `tools/art-check/tests`: Messung an einer Testfigur (Höhe bekannt), Abweichung erkannt.
- App-Tests unverändert grün (`HealerSplitterAppTests` verlangt drei verschiedene Größen,
  `BossAppTests` den König größer als die Panzerbestie).
- Kontaktabzug in der CI und Bildpaar je Figur ansehen: kein Pumpen, Fuß auf dem Anker.
