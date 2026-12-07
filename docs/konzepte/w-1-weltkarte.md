# Konzept W-1: Die Weltkarte

Status: **[ENTSCHIEDEN]** im Kern (Karten S48, S49), Umsetzungsentscheidungen D-355 bis D-359 [gilt] ·
Stand 06.12.2026 · Version 0.68.0 · Grundlage: [Konzept Region 2 und Weltkarte](region-2-und-weltkarte.md),
Teil 3 und Abschnitt 4.2. Bilder: [art/karten/welt](../../art/karten/welt/ENTSTEHUNG.md).

## Ziel

„Spielen“ führt nicht mehr direkt in Region 1, sondern auf eine große gemalte Welt mit fünf Regionen.
Ein Tipp auf eine offene Region fliegt durch die Wolken hinein und landet ohne Schnitt auf der
Regionskarte (Match-Cut, D-350). Gesperrte Regionen liegen unter Wolken und sagen in einem Satz,
was sie öffnet. Nach dem Sieg über den Moorkönig reißen die Wolken über dem Eisengipfel genau
einmal auf (D-351). Region 2 selbst kommt mit R2-A bis R2-F; bis dahin steht dort „bald“.

## Umfang

- Kern: `WorldConfig` mit Regionen, Lage im Bild, Sperren und der goldenen Straße; Zustand je Region
  aus dem vorhandenen Fortschritt; Prüfung beim Laden.
- Bild: Weltbild 2732×1708 aus dem gemalten Entwurf welt-7 mit eingesetzter Regionskarte, drei
  freigestellte Wolkenbänke.
- App: Schirm `world` zwischen Hauptmenü und Regionskarte, Flug hinein (1,6 s) und hinaus (1,1 s),
  Aufreißen (4,6 s), Infotafel für gesperrte Regionen, Sterne der ganzen Welt in der Kopfzeile.
- Ton aus vorhandenen Klängen, Tests in Kern, App und E2E.

## Architektur

**Kern (`OddlingsCore/World.swift`, nur Foundation).** `world.json` beschreibt jede Region mit
Kennung, optionaler Kampagne, Rechteck in Anteilen des Bildes und Sperren (`after`, `purchase`,
`expansion`). `WorldConfig.state(of:campaigns:progress:)` liefert `open`, `completed`, `comingSoon`
oder `locked(reason)`; eine Region gilt als besiegt, wenn ihre Bossmission (letzter Knoten der
Kampagne) gewonnen ist. `pendingReveals` nennt Regionen, deren Sperre fällt und die noch nicht
aufgerissen wurden. Die Prüfung beim Laden lehnt ab: doppelte Kennungen, Rechtecke außerhalb des
Bildes oder überlappend, unbekannte oder spätere `after`, eine erste Region mit Sperre, unbekannte
Kampagnen, Knotenkennungen, die in zwei Regionen vorkommen, ein Rechteck, das nicht das
Seitenverhältnis der Regionskarte (1,6) hat, und eine Straße außerhalb des Bildes.

**Ein Fortschritt für die ganze Welt (D-355).** Das Konzept sah Schema 5 mit einem Fortschritt je
Region vor. Weil Knotenkennungen weltweit eindeutig sein müssen (die Prüfung erzwingt das), reicht
der vorhandene `CampaignProgress` für alle Regionen. Kein neues Schema, keine Migration, kein Risiko
für vorhandene Spielstände.

**Aufreißen als Einstellung (D-356).** Ob das Aufreißen schon lief, ist Darstellung, keine
Spielregel. Es liegt wie `GuideMemory` in `UserDefaults` (`WorldMemory`, Schlüssel `world.revealed`).
Geht es verloren, läuft das Aufreißen höchstens einmal mehr.

**App.** `App/World/`:
- `WorldFlight` rechnet rein und testbar: Bildrechteck, Kamera (Maßstab und Versatz, die das
  Regionsrechteck genau auf `CampaignMapView.mapRect` legen), Zeitlinien für Flug und Aufreißen.
- `WorldMapView` zeichnet Bild, entsättigte Schattenregionen unter Wolken, die goldene Straße,
  Wolkenbänke, Regionsknöpfe aus Holzschild-Haut und die Überblendungen; Zeit kommt aus
  `TimelineView(.animation)` (D-359).
- `AppFlow` hat den Schirm `.world`, `enterRegion`, `leaveRegion` und `mapArrival`. Nach einem
  Sieg, der eine Region öffnet, führt „zurück“ auf die Welt statt auf die Regionskarte, damit das
  Aufreißen sofort sichtbar ist.
- `CampaignMapView` übernimmt das Ende des Flugs: Weiß blendet aus, Knoten fallen gestaffelt ein.
  Ihr Zurück-Knopf heißt „Welt“.

**Match-Cut.** Die Regionskarte ist im Weltbild genau an ihrem Rechteck eingesetzt
(D-357). Die Kamera fährt dieses Rechteck auf die Fläche, die die Regionskarte links der Tafel
einnimmt; am Höhepunkt der Wolken (0,9 s) wechselt der Schirm. Was danach steht, ist dasselbe Bild
in derselben Lage.

## Bedienentscheidungen

- Tipp auf offene Region: Flug hinein; ein zweiter Tipp überspringt.
- Tipp auf gesperrte Region: kurzes Rütteln, Klang „gesperrt“, Infotafel mit Name, Boss und Satz,
  was sie öffnet. Kein Kaufknopf, kein Countdown (D-351).
- „Bald“: Wolken sind fort, Tafel sagt, dass die Missionen mit dem nächsten Update kommen.
- „Bewegung reduzieren“: Überblendung von 0,35 s statt Flug, Aufreißen ohne Kamerafahrt (D-359).
- VoiceOver liest jede Region als Knopf mit Zustand („offen, 12 von 33 Sternen“).

## Entscheidungen

| Nr. | Entscheidung | Status |
|---|---|---|
| D-355 | Ein `CampaignProgress` für alle Regionen, Knotenkennungen weltweit eindeutig; kein Schema 5 | gilt |
| D-356 | „Aufreißen gesehen“ in `UserDefaults` (`WorldMemory`), nicht im Spielstand | gilt |
| D-357 | Weltbild = welt-7 hochskaliert, Regionskarte am Rechteck eingesetzt; `art-check` misst die Lage | gilt |
| D-358 | Klänge der Weltkarte aus vorhandenen CC0-Klängen, tiefer gestimmt (D-082) | gilt |
| D-359 | Fahrt mit SwiftUI `TimelineView` statt SpriteKit; „Bewegung reduzieren“ als Überblendung | gilt |

D-359 weicht vom Konzept (SpriteKit-Szene) ab: Die Fahrt ist eine Transformation eines einzigen
Bildes mit drei Wolkenebenen. Das kann SwiftUI flüssig, und es spart eine zweite Szene samt
Lebenszyklus neben dem Kampfplatz. Brauchen spätere Regionen Partikel und Leben unter den Wolken
in größerer Menge, wird die Szene nachgezogen.

## Sicherheit

`world.json` liegt im Bündel und wird beim Laden vollständig geprüft; ein Fehler hält den Start an
wie bei jeder Balance-Datei. `WorldMemory` speichert nur Kennungen als Zeichenketten und filtert
beim Lesen alles andere heraus. Kein Netz, keine neuen Rechte.

## Tests

- Kern (`WorldTests`, 12): mitgelieferte Welt gültig, Zustände je Fortschritt, Aufreißen einmal,
  jede Prüfregel einmal rot.
- App (`WorldMapTests`, 13): Kamera legt das Regionsrechteck auf die Kartenfläche, Zeitlinien
  monoton und vollständig, Flow (Welt → Region → Welt, Sieg öffnet Region), `WorldMemory`, Texte,
  Bilder im Katalog. `SoundMapTests` prüft die drei neuen Momente.
- E2E (`WorldE2ETests`, 3): in den Flüsterwald fliegen und zurück; gesperrte Region erklärt sich und
  bleibt zu; nach dem Moorkönig reißt der Eisengipfel genau einmal auf (auch nach Neustart nicht
  wieder). Vorhandene E2E-Tests gehen über `openRegionOne()`.
- Bild (`art-check`, Klasse `Weltkarte`): Regionskarte liegt im Weltbild (Korrelation über 0,9,
  verschoben unter 0,6), Wolken sind freigestellt.

## Nicht drin

Missionen der Region 2 (R2-A ff.), Zoomen mit zwei Fingern, Leben unter den Wolken (Rauch, Vögel),
Kauf (Phase 5), Bilder der übrigen Regionskarten (kommen mit ihrer Region und ersetzen dann ihren
Ausschnitt im Weltbild).
