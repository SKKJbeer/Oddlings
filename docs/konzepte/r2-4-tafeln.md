# R2-4 Tafeln in der Haut der Holzschilder

Status: **[ENTSCHIEDEN]** als Teil von Review 2 (S38, D-210, Plan R2-4) · Stand 30.11.2026 ·
Befunde U6 und U7 aus [Review 2](aaa-review-2-gesamtstand.md).

## Ziel

Avatar, Talente, Ausrüstung, Schmiede, Volkswahl, Pause und die Ergebnistafel sehen aus
wie die Holzschilder der Kopfleiste (D-180). Bisher waren die großen Tafeln flaches Braun
ohne Licht, und das Band der Niederlage war ein graues Schild, das zu keinem anderen
Schild passte.

## Umfang

- **Eine Haut** `WoodSkin` in `App/UI/UITheme.swift`. Das Licht kommt von oben: der Kopf ist hell,
  der Fuß dunkel. Dazu kommen eine Innenkante, die Kontur und eine dunkle Unterkante für Dicke. Es gibt
  drei Töne: Holz, Gold und Farbe (Band). Ein Rahmen in Gold markiert Gewähltes.
- **Nutzer**: `WoodBackground` (Tafeln, mit weichem Schatten), `woodCard` (Zeilen in
  Tafeln: Talent, Ausrüstung, Schmiede, Volk), `HudPlaque` (Kopfleiste) und `Banner`
  (Sieg, Niederlage). Vorher gab es fünf eigene Fassungen derselben Form.
- **Avatar-Schirm** steht auf dem gemalten Kampfplatz von Mission 1, abgedunkelt
  (`PaintedBackdrop`), statt auf einem braunen Verlauf.
- Nicht im Umfang: eine gemalte Holztextur (`ui_panel_wood`, 9-teilig). Der Weg
  dafür bleibt offen, `WoodBackground` nimmt sie, sobald sie im Katalog liegt.

## Architektur

Nur Darstellung in `App/UI` und den Schirmen, kein Zustand, keine Simulation. Farben
kommen weiter aus `UITheme`, Zahlen für Licht und Schatten stehen an einer Stelle
(`WoodSkin`, `WoodBackground`).

## Bedienung und Lesbarkeit

Text bleibt Creme auf Holz. Der hellste Ton des Verlaufs (`woodFace`) liegt mit Creme
über 9 : 1 (Grenze 4,5 : 1, 07 Abschnitt 6). Gewählte Zeilen behalten den goldenen
Rahmen in 4 pt. Kennungen für Tests und VoiceOver bleiben unverändert.

## Testplan

- `scripts/regeln-pruefen.sh`: Keine eigene Holzfläche (`.fill(LinearGradient(colors:
  [UITheme.woodFace …`) außerhalb von `UITheme.swift`. Mit dem alten Stand rot
  (vier Stellen), danach grün.
- App-Bau, App-Tests und E2E in der CI: Avatar, Schmiede, Volkswahl und Ergebnis
  behalten ihre Kennungen und Abläufe.
- Bilder: Die Schirmfotos der UI-Tests (Avatar, Schmiede, Ergebnis) im CI-Lauf ansehen.
