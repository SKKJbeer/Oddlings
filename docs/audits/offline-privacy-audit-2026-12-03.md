# Offline- und Datenschutzprüfung – statischer Repository-Audit

**Prüfstand:** 03.12.2026  
**Geprüfter Stand:** `main`, Version 0.63.0 laut Projektstand vom 02.12.2026  
**Status:** Statischer Code-/Konfigurationsaudit durchgeführt; echte Geräteprüfung und vollständige Apple-Datenschutzdeklaration noch offen.

## Ergebnis in Kürze

Der sichtbare Projektaufbau passt zum Offline-first-Ansatz: Die XcodeGen-Konfiguration bindet nur das lokale Swift-Paket `Packages/OddlingsCore` ein. Dessen `Package.swift` deklariert keine externen Paketabhängigkeiten. Die CI setzt auf `contents: read`, und der vorhandene Architektur-Guard sucht in `App/` und `Packages/` nach mehreren typischen Netzwerk-APIs.

In den durchsuchten Repository-Inhalten wurde kein Treffer für tatsächliche Verwendungen von `URLSession`, `NWConnection`, `URLRequest` oder `WKWebView` gefunden; die Treffer stammen nur aus dem Prüfskript selbst. Auch Suchen nach Firebase, Crashlytics und Telemetry lieferten keine passenden Implementierungstreffer. Das ist ein positiver statischer Befund, aber kein Beweis, dass keinerlei Datenfluss über alle eingebundenen Apple-Systemdienste oder Build-Artefakte stattfindet.

**Noch nicht freigegeben:** Aussagen wie „no tracking“, „collects no data“ oder eine uneingeschränkte Datenschutzbehauptung. Ebenso ist „läuft vollständig offline“ erst nach einem echten iPhone-Test im Flugmodus praktisch abgenommen.

## 1. Geprüfte Quellen und Befunde

| Quelle | Befund | Bewertung |
|---|---|---|
| `project.yml` | App bindet das lokale Paket `OddlingsCore` ein; keine externen Swift-Package-Referenzen in dieser Datei | Positiv |
| `Packages/OddlingsCore/Package.swift` | Abhängigkeiten nur zwischen lokalen Targets `OddlingsCore`, `OddlingsLab` und `oddlings-balance`; keine externen Package-URLs | Positiv |
| `scripts/regeln-pruefen.sh` | Netzwerk-Guard sucht `URLSession`, `NWConnection`, `URLRequest`, `WKWebView` in App und Packages | Positiv, aber begrenzte Suchliste |
| `.github/workflows/ci.yml` | Workflow-Rechte auf `contents: read` begrenzt; keine App-seitige Telemetrie ersichtlich | Positiv für CI-Rechte |
| `App/Flow/SaveLocation.swift` | Produktivspeicher liegt unter Application Support; temporärer Speicherpfad nur für Debug-E2E | Lokal |
| `Packages/OddlingsCore/Sources/OddlingsCore/SaveStore.swift` | JSON-Spielstand wird lokal atomar geschrieben, vorherige Fassung bleibt erhalten; Größe und Schema werden geprüft | Lokal |
| `App/Flow/AppSettings.swift` | Lautstärke, Haptik und Einstiegshinweise liegen in `UserDefaults` | Lokal |
| `CLAUDE.md` / Vision | Kein Netzcode im MVP; offline spielbar ist Teil der Produktvision | Verbindliche Projektgrenze |
| `docs/game-design/06-monetization.md` | Monetarisierung ist nicht Teil des MVP; kein Code vor Phase 5 | Verbindliche Projektgrenze |

### Suchlauf

Repository-Suche auf `main` nach:

- `URLSession`, `NWConnection`, `URLRequest`, `WKWebView`
- `Firebase`, `Crashlytics`, `Analytics`, `Telemetry`

Bei den vier Netzwerk-API-Begriffen erschienen als Treffer nur die Muster im Guard-Skript. Für Firebase, Crashlytics und Telemetry wurden keine passenden Implementierungen gefunden. Eine Suche ist kein vollständiger Beweis: dynamisch geladene Frameworks, native Apple-Dienste, Build-Skripte oder nicht indexierte Dateien müssen gegebenenfalls gesondert geprüft werden.

## 2. Lokale Datenhaltung

Nach den geprüften Implementierungen:

- Spielfortschritt und laufende Mission werden als lokaler JSON-Spielstand über `SaveStore` gesichert.
- Der produktive Speicherort wird von `SaveLocation` unter Application Support gewählt.
- Geräteeinstellungen werden separat in `UserDefaults` gespeichert.
- Es wurde in den geprüften Dateien kein Upload- oder Synchronisationspfad gefunden.

Daraus folgt: Die dokumentierten Spiel- und Einstellungsdaten werden in diesen Pfaden lokal verarbeitet. Das allein beantwortet noch nicht, ob iOS, App Store oder optionale Apple-Systemdienste Diagnosedaten außerhalb dieser Implementierungen verarbeiten.

## 3. Bestehende Schutzmaßnahmen und Lücken

### Bereits vorhanden

- CI prüft die Architektur- und Sicherheitsregeln über `scripts/regeln-pruefen.sh`.
- Netzwerk-APIs aus der bestehenden Sperrliste sind in App und Packages verboten.
- `OddlingsCore` bleibt ein Foundation-basiertes Swift-Paket.
- Die CI-Workflow-Berechtigung ist auf `contents: read` begrenzt.

### Begrenzungen des Guards

Der Guard ist eine Quelltextsuche und kein vollständiger Netzwerk-Sandbox-Test. Er sucht derzeit nur nach vier konkreten API-Begriffen. Andere mögliche Netzwerkwege oder neu hinzugefügte SDKs könnten außerhalb dieser Liste liegen. Der Guard sollte nicht pauschal erweitert werden, ohne konkrete, im Projekt relevante APIs und Fehlalarme zu prüfen.

**Empfehlung [VORSCHLAG]:** In einem eigenen kleinen Folgepaket die Sperrliste anhand tatsächlich verwendeter Apple-Frameworks und möglicher SDK-Einstiegspunkte gezielt erweitern. Keine pauschale Freigabe und keine StoreKit-Ausnahme vor Phase 5.

## 4. Privacy Manifest und App-Store-Angaben

Bei der geprüften Pfadabfrage wurde `App/PrivacyInfo.xcprivacy` nicht gefunden. Das bedeutet nicht automatisch, dass ein Manifest zwingend fehlt oder dass die App unvollständig deklariert ist. Vor einer Entscheidung müssen die tatsächlich verwendeten Required-Reason-APIs und alle eingebundenen SDKs anhand der aktuellen Apple-Vorgaben abgeglichen werden.

**Offen:**
- Vollständige Inventarliste der eingebundenen Frameworks/SDKs aus dem erzeugten Xcode-Projekt und finalen App-Bundle.
- Prüfung, ob ein Privacy Manifest erforderlich ist und welche Required-Reason-Angaben tatsächlich zutreffen.
- Abgleich der App-Store-Connect-Datenschutzangaben mit allen App- und SDK-Datenflüssen.

Keine Datenkategorie und kein „Tracking“-Status wird in diesem Audit erfunden oder vorweggenommen.

## 4a. Gefundene Dokumentationsabweichung

Die Architekturübersicht beschreibt den Spielstand in `SaveGame.swift` / `SaveStore.swift` als Schema 3, während `docs/technical/data-models.md` Schema 4 nennt. Der geprüfte `SaveStore.swift`-Code delegiert die Schema-Behandlung an `SaveGameCodec`; aus den hier geprüften Ausschnitten wird die tatsächlich aktuelle Schema-Version nicht unabhängig bestimmt.

**Folge:** Vor einer späteren Änderung am Speicherformat sollte die Versionsangabe zwischen Architektur- und Datenmodell-Dokumentation abgeglichen werden. Diese Abweichung ist kein Beleg für einen Fehler beim Speichern und wurde in diesem Audit bewusst nicht automatisch korrigiert.

## 5. Manuelle Offline-Abnahme auf echtem iPhone – teilweise bestätigt

**Rückmeldung des Nutzers am 03.12.2026:** Im Flugmodus wurde Oddlings gestartet; das Menü erscheint. Beim Schließen der App während einer Mission und erneutem Öffnen wird die Mission angehalten und das Menü angezeigt. Damit ist der grundlegende Offline-Start und das sichere Zurückkehren aus einer laufenden Mission manuell bestätigt.

**Noch nicht dokumentiert:** iPhone-Modell, iOS-Version, exakte App-Buildnummer sowie Audio-/Haptik- und Einstellungsprüfung. Die vollständige Offline-Abnahme ist deshalb noch nicht abgeschlossen.

Bereits bestätigte Schritte:
- [x] App im Flugmodus starten und Menü anzeigen.
- [x] App während einer Mission schließen und erneut öffnen; Mission wird angehalten und das Menü erscheint.

Weitere Schritte für die vollständige Abnahme:

1. Kampagnenkarte öffnen und bereits freigeschaltete Mission starten.
2. Türme bauen, Welle spielen, pausieren und fortsetzen.
3. Prüfen, ob der Missionszustand nach dem erneuten Öffnen korrekt erhalten bleibt.
4. Audio, Haptik und lokale Einstellungen prüfen.
5. Flugmodus beenden und beobachten, ob dadurch ein unerwarteter Pflicht-Sync oder eine Sperre entsteht.

Pro Schritt Ergebnis, Buildnummer, iOS-Version und Auffälligkeiten notieren. Bei einem Fehler mit reproduzierbarem Ablauf ein Folge-Issue eröffnen.

## 6. Projektregeln und nächste Schritte

- Monetarisierung bleibt gemäß `CLAUDE.md`, Roadmap und `docs/game-design/06-monetization.md` bis Phase 5 ohne Code.
- Kein Backend, Login, Cloud-Save, Analytics-, Werbe- oder Tracking-SDK hinzufügen.
- Kein Code wird auf `main` geschrieben; Änderungen erfolgen über diesen Feature-Branch und PR.
- Erst nach dem Geräte- und Privacy-Abgleich dürfen Marketingaussagen final formuliert werden.

### Abnahmestatus

- [x] Statischer Repository-Suchlauf für bekannte Netzwerk- und Telemetriebegriffe.
- [x] XcodeGen- und Swift-Package-Abhängigkeiten geprüft.
- [x] Lokale Speicherpfade und Einstellungen stichprobenartig anhand der Implementierung geprüft.
- [x] Bestehenden CI-Netzwerk-Guard und CI-Rechte geprüft.
- [ ] Vollständiges SDK-/Framework-Inventar aus finalem App-Bundle.
- [ ] Required-Reason-API- und Privacy-Manifest-Prüfung anhand aktueller Apple-Vorgaben.
- [ ] Datenschutzangaben in App Store Connect mit den Datenflüssen abgeglichen.
- [ ] Vollständige Offline-Abnahme auf echtem iPhone protokolliert (Start, Mission, Audio/Haptik/Einstellungen, Rückkehr aus Flugmodus).
