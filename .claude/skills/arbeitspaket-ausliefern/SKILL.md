---
name: arbeitspaket-ausliefern
description: Ein Arbeitspaket von Oddlings bis TestFlight bringen – Tests, Regeln, Änderungsprotokoll, PR, grüne CI, Zusammenführen, Bau VALID. Für jedes WP und jede Korrektur.
---

# Arbeitspaket ausliefern

Gilt für jedes Arbeitspaket (WP) aus `docs/production/backlog.md` und für jede
Korrektur. Grundlage sind die Absprachen in `CLAUDE.md`, Abschnitte
„Arbeitsweise“ und „Qualität und Sicherheit“.

## 1. Vorher

1. `git fetch origin main`, Zweig `claude/…` frisch von `origin/main`.
   Es gibt nur einen Push-Zweig: PRs laufen nacheinander, nie zwei offen.
2. Abnahmekriterien des WP im Backlog lesen, dazu die Dokumente, auf die es
   verweist. Vor Designarbeit: `docs/game-design/market-analysis.md`, Abschnitt 7.
3. **Konzept schreiben, bevor Code entsteht** (Steffen, 25.10.2026):
   `docs/konzepte/<wp>-<name>.md` mit Ziel, Umfang und Abgrenzung, Architektur
   (Datenfluss, welche Schicht was darf, Bezug auf die Architekturregeln),
   Bedienentscheidungen mit Kennzeichnung, Sicherheit, Testplan je Ebene.
   Vorlage: `docs/konzepte/wp-12-14-spielbare-mission.md`. Nur kleine
   Korrekturen kommen ohne Konzept aus.
4. Berührt das WP Spielgefühl, Architektur, Aufwand oder Geld und ist die Frage
   nicht entschieden: Steffen fragen (Optionen mit Empfehlung), auf der
   Empfehlung weiterarbeiten, Antwort ins Entscheidungsprotokoll.

## 2. Umsetzen

- **Jedes Feature, das man auf dem Bildschirm sieht, bekommt seinen
  End-zu-End-Fall in `AppUITests/`** (Steffen, 25.10.2026, D-029), über
  `E2EApp`, Zahlen aus der Missionsdatei. Konzept: `docs/konzepte/e2e-tests.md`.

- Regeln in `Packages/OddlingsCore`, Darstellung in `App/`. Zahlen nur in
  `mvp-mission-01.json`.
- **Tests gehören dazu.** Jede neue Regel und jedes neue Verhalten bekommt einen
  Test, Regeln im Paket (Swift Testing), Darstellung in `AppTests/` (XCTest).
- Jeder neue Test wird einmal rot gesehen: Quelle sichern, Fehler einbauen,
  Lauf ansehen, Quelle zurück.
- Kann etwas Neues automatisch geprüft werden (eine Regel, ein Verbot, ein
  Format), kommt die Prüfung in die CI, meist in `scripts/regeln-pruefen.sh`.

## 3. Prüfen vor dem Push

```bash
export PATH=/opt/swift/usr/bin:$PATH        # Cloud-Sitzung
swift test -c release -Xswiftc -enable-testing --package-path Packages/OddlingsCore
scripts/regeln-pruefen.sh
```

Balance berührt? Ergebnis der `BalanceTests` in
`docs/game-design/04-economy-and-balance.md` nachtragen.
Die App baut nur auf dem Mac: über die App erst etwas sagen, wenn der CI-Lauf
`iphone` grün ist.

## 4. Dokumente nachziehen (Pflicht, D-067)

Steffen, 27.10.2026: Architektur und Design werden bei **jeder** Auslieferung
mitgezogen, damit Struktur und Dokumentation sauber bleiben. Ein PR ohne passende
Doku ist nicht fertig. Gehe die Tabelle durch und fasse an, was zutrifft:

| Wenn der PR … | dann im selben PR |
|---|---|
| eine Version hebt | `CHANGELOG.md` oben, `MARKETING_VERSION` in `project.yml`, `CLAUDE.md` „Stand“, `docs/production/status.md` neu schreiben, Roadmap-Zeile „Ausgeliefert“ (die CI prüft die Version in `CLAUDE.md` und `status.md`) |
| einen Ordner unter `App/` oder eine Datei im Kern anlegt, umbenennt oder löscht | `docs/technical/architecture.md` §5 (Kern-Tabelle) und §6 (Module) – die CI prüft beides |
| einen Datenfluss oder eine Schichtgrenze ändert | `architecture.md` §6 Datenfluss, bei Regelbruch Eintrag im Entscheidungsprotokoll |
| ein Feld in Konfiguration, Zustand, Spielstand, Kampagne ändert | `docs/technical/data-models.md`, Schemaversion und Migration nennen |
| einen E2E-Fall oder Testschalter hinzufügt | `docs/technical/testing-strategy.md`, Tabelle und Schalterliste |
| Spielregeln, Werte, Völker, Avatar, Kampagne ändert | das zuständige `docs/game-design/0x-*.md`; Werte nur in der JSON, Messung in 04 |
| einen Schirm, Ablauf oder ein Bedienelement ändert | `docs/game-design/07-ui-ux.md` (Schirmfolge, Abschnitt des Schirms) |
| Bilder, Figuren, Effekte, Werkzeuge der Grafik ändert | `docs/art/` (Art-Direction, Asset-Vertrag, Figuren), `ENTSTEHUNG.md` der Bildgruppe |
| eine Entscheidung von Steffen umsetzt oder bringt | Entscheidungsprotokoll, Fachdokument, Register `offene-fragen.md` |
| ein Paket abschließt oder ein neues anlegt | `docs/production/roadmap.md` (Als Nächstes, Ausgeliefert), Backlog abhaken |
| eine neue Absprache oder einen Ablauf bringt | `CLAUDE.md` oder ein Skill unter `.claude/skills/`, genau einmal |

Danach `scripts/regeln-pruefen.sh` (prüft Verweise, Nummern und den Doku-Stand).

### Entscheidungskarten

Jede Karte an Steffen (`request_decision`) im selben Zug dem Coordinator melden
(`message_coordinator`: Frage, Thread, Empfehlung, was sie blockiert), damit er sie
im Projektchat mit Link zeigt, und in der Roadmap unter „Wartet auf Steffen“
eintragen. Ist sie beantwortet: Entscheidungsprotokoll, Fachdokument, Zeile in der
Roadmap streichen. Eine Karte, die niemand sieht, blockiert still (27.10.2026: zwei
Karten lagen unbemerkt einen Tag).

## 5. PR und Zusammenführen

1. Push, PR auf `main`, PR-Abo einschalten.
2. CI rot: Ursache aus dem Protokoll, beheben, neu pushen. Nie einen Test
   abschalten.
3. CI grün (`regeln`, `core-linux`, `iphone`): selbst zusammenführen
   (Steffens Auftrag vom 25.10.2026), mit dem vollen Commit-Hash.

## 6. Bis aufs Gerät

Fertig heißt: Bau VALID in TestFlight, nicht „auf main“.

1. Nach dem Zusammenführen läuft `testflight.yml`, wenn App, Paket oder
   `project.yml` geändert sind. Den Lauf ansehen, nicht annehmen:
   ```bash
   gh api 'repos/SKKJbeer/Oddlings/actions/workflows/testflight.yml/runs?per_page=3' \
     --jq '.workflow_runs[]|"\(.run_number) \(.head_sha[0:7]) \(.conclusion)"'
   ```
2. Rot: fehlgeschlagenen Schritt im Protokoll suchen, beheben, als Korrektur
   ausliefern. (Bauten 6 bis 11 scheiterten unbemerkt, weil niemand nachsah.)
3. Grün: Laufnummer = Baunummer. Im `CHANGELOG.md` beim Eintrag nachtragen,
   dazu Spalte „Bau“ in der Roadmap („Ausgeliefert“) und `status.md`, im nächsten PR mit.

## 7. macOS-Build und TestFlight (verbindlicher Ablauf)

Der maßgebliche Ablauf ist **GitHub Actions auf einem macOS-Runner**. Nicht lokal
auf einem Mac archivieren und keine IPA manuell hochladen.

1. Vor dem Merge müssen die PR-Prüfungen `regeln`, `art`, `core-linux` und
   `iphone` erfolgreich sein. Der `iphone`-Job baut Debug und Release, führt
   App-/UI-Tests aus und startet die App im Simulator. Ein grüner Linux-Core-Job
   ersetzt den macOS-App-Bau nicht.
2. Nach dem Merge auf `main` startet
   `.github/workflows/testflight.yml` automatisch bei Änderungen an `App/**`,
   `Packages/**`, `project.yml` oder den dort aufgeführten Build-Skripten.
   Für einen gezielten erneuten Upload kann der Workflow in GitHub Actions mit
   **Run workflow** auf `main` manuell gestartet werden.
3. Der Job läuft auf dem Bild `xcode-27`. Er installiert XcodeGen und wählt über
   `scripts/xcode-waehlen.sh` das neueste verfügbare Xcode; das Skript prüft das
   iOS-SDK (mindestens 27, `MIN_SDK`), nicht die Xcode-Nummer (D-400, D-401). Danach erzeugt `xcodegen generate`
   das nicht eingecheckte Xcode-Projekt.
4. Die Versionsnummer kommt aus `MARKETING_VERSION` in `project.yml`.
   `CURRENT_PROJECT_VERSION` wird beim Archivieren mit
   `github.run_number` überschrieben. Jede Ausführung verbraucht eine neue
   Baunummer – auch ein fehlgeschlagener Lauf. Die Baunummer nicht manuell
   zurücksetzen oder wiederverwenden.
5. Erforderliche Repository-Secrets (niemals committen, ausgeben oder in Logs
   kopieren):
   - `APPLE_TEAM_ID`
   - `APP_STORE_CONNECT_KEY_ID`
   - `APP_STORE_CONNECT_ISSUER_ID`
   - `APP_STORE_CONNECT_KEY_P8`

   Der App-Store-Connect-API-Schlüssel benötigt die in
   `scripts/apple.py` dokumentierte Admin-Rolle. Der Workflow prüft die Secrets
   am Anfang und bricht mit einer klaren Meldung ab, wenn etwas fehlt.
6. `scripts/apple.py vorbereiten` prüft Bundle-ID und App-Eintrag
   `de.skkjbeer.oddlings`. Falls Apple den App-Eintrag noch nicht kennt, muss
   er einmalig manuell in App Store Connect mit genau dieser Bundle-ID angelegt
   werden; danach den Workflow erneut starten.
7. `scripts/apple.py signatur-anlegen` erzeugt für diesen Lauf ein
   Distribution-Zertifikat und App-Store-Profil über die Apple-API. Der private
   Schlüssel entsteht auf dem Runner und verlässt ihn nicht. Zertifikat und
   Profil werden nach dem Upload wieder gelöscht; der Keychain wird ebenfalls
   entfernt.
8. Der Runner archiviert **Release** für `generic/platform=iOS`, exportiert
   und lädt direkt zu App Store Connect hoch. Anschließend wartet
   `scripts/apple.py testflight` auf Apples Status **VALID**. Erst dann gilt
   der Build als ausgeliefert; der Workflow ordnet ihn der internen TestFlight-
   Gruppe **„Team“** zu.
9. Nach dem Lauf immer den tatsächlichen Workflow-Status und den Apple-Status
   prüfen. Bei Rot Job-Logs lesen, Ursache beheben und einen neuen Lauf starten.
   „Upload abgeschlossen“ oder ein grüner Archive-Schritt reicht nicht: Nur
   **VALID** bedeutet, dass der Build in TestFlight installierbar ist.
10. Nach VALID Version und Baunummer im selben bzw. nächsten Doku-PR in
    `CHANGELOG.md`, Roadmap und `docs/production/status.md` nachtragen.

### Häufige Blocker

- **Secret fehlt:** Repository → Settings → Secrets and variables → Actions;
  Secret-Namen exakt wie oben prüfen. Keine Secret-Werte in Chat, Issue oder
  Commit posten.
- **App-Eintrag fehlt:** App Store Connect → Apps → + → Neue App, Plattform iOS,
  Bundle-ID `de.skkjbeer.oddlings`; danach Workflow erneut starten.
- **Xcode/SDK zu alt** (oder Apple meldet ITMS-90725): `scripts/xcode-waehlen.sh`
  muss ein iOS-SDK ab `MIN_SDK` finden. Für das nächste Pflicht-SDK `runs-on`
  (`xcode-NN`) und `MIN_SDK` gemeinsam heben, `regeln-pruefen.sh` verlangt beides. Nicht den SDK-Check umgehen; stattdessen ein passendes macOS-Runner-
  Image verwenden.
- **Apple meldet FAILED/INVALID:** den konkreten Fehler aus App Store Connect
  bzw. dem Workflow-Log beheben. Nicht bloß den Lauf wiederholen.

## 8. Melden

Kurz an Steffen: was ausgeliefert ist, Version und Bau, Link zum Actions-Lauf,
Bestätigung **VALID** und Gruppe „Team“, sowie was noch offen ist. Nie einen
Build als TestFlight-verfügbar bezeichnen, bevor Apple VALID gemeldet hat.


Kurz an Steffen: was ausgeliefert ist, Version und Bau, was offen ist. Keine
Zwischenmeldungen ohne Ergebnis.
