# Konzept: Offline- und Datenschutzprüfung

**Status: [VORSCHLAG] – noch keine Implementierung freigegeben**

## Ziel

Den bestehenden Offline-Anspruch von Oddlings anhand des aktuellen Repository-Stands und eines reproduzierbaren Gerätetests prüfen. Das Ergebnis soll belastbar zeigen, welche Aussagen für App Store und Marketing tatsächlich zutreffen.

Die Prüfung verändert zunächst weder Spielverhalten noch Netzwerkarchitektur. Sie erfindet keine zusätzlichen Datenerhebungen und führt keine Analytics-, Werbe- oder sonstigen Drittanbieter-SDKs ein.

## Ausgangslage aus dem Repository

- Die Vision beschreibt Oddlings als offline und fair.
- `CLAUDE.md` hält fest: kein Netzcode im MVP; Monetarisierung ist nicht Teil des MVP und darf nicht vor Phase 5 umgesetzt werden.
- `scripts/regeln-pruefen.sh` verbietet bereits `URLSession`, `NWConnection`, `URLRequest` und `WKWebView` in `App/` und `Packages/`.
- Die App speichert den Spielfortschritt lokal und kann eine laufende Mission nach einem App-Neustart fortsetzen.
- Der aktuelle Projektstatus nennt den externen Spieltest WP-15 als offen.

Diese Punkte sind Ausgangshypothesen, keine vollständige Datenschutzprüfung.

## Umfang dieses Arbeitspakets

### 1. Bestandsaufnahme

- Alle Swift-Pakete, eingebundenen SDKs, Ressourcen, Build-Skripte und relevanten Xcode-/XcodeGen-Einstellungen inventarisieren.
- Im gesamten Repository nach Netzwerk- und Telemetriepfaden suchen, unter anderem `URLSession`, `URLRequest`, `NWConnection`, WebViews, Analytics, Crash-Reporting, Werbung und externen SDK-Initialisierungen.
- Lokale Speicherorte und gespeicherte Datenarten dokumentieren.
- Prüfen, ob ein Privacy Manifest (`PrivacyInfo.xcprivacy`) vorhanden oder aufgrund tatsächlich verwendeter APIs/SDKs erforderlich ist. Keine pauschale Datei ohne belegten Bedarf hinzufügen.
- Apple-Datenschutzangaben erst nach Abgleich mit den tatsächlichen Datenflüssen formulieren.

### 2. Offline-Abnahme auf einem echten iPhone

Im Flugmodus prüfen und Ergebnis mit Gerät, iOS-Version und App-Build dokumentieren:

1. App kalt starten.
2. Hauptmenü und Einstellungen öffnen.
3. Kampagnenkarte und bereits freigeschaltete Missionen öffnen.
4. Eine Mission spielen, pausieren und fortsetzen.
5. App während einer laufenden Mission beenden und neu starten.
6. Prüfen, ob der lokale Spielstand korrekt wiederhergestellt wird.
7. Audio und die übrigen lokal verfügbaren Funktionen prüfen.

Jeder fehlgeschlagene Schritt wird mit reproduzierbarem Ablauf und erwarteter/tatsächlicher Beobachtung dokumentiert.

### 3. Automatisierte Absicherung

- Den bestehenden Netzwerk-Guard in `scripts/regeln-pruefen.sh` beibehalten.
- Nur tatsächlich gefundene, relevante Lücken schließen.
- Keine allgemeine Netzwerk-Ausnahme einführen.
- Falls eine spätere Plattformfunktion einen externen Dienst benötigt, muss sie separat begründet, eng gekapselt und ausdrücklich entschieden werden.
- Tests für lokale Speicherung und Wiederherstellung ergänzen, falls die Bestandsaufnahme eine nicht abgedeckte Regression erkennt.

## Nicht-Ziele

- Keine StoreKit-Implementierung.
- Kein Backend, Login, Cloud-Save oder Multiplayer.
- Keine Analytics-, Werbe-, Tracking- oder Crash-Reporting-SDKs hinzufügen.
- Keine Änderungen an Spielbalance, Missionen oder Monetarisierung.
- Keine Marketingaussage wie „no tracking“ oder „collects no data“ ohne abgeschlossene Prüfung.

## Abhängigkeiten und Projektregeln

- Ein Arbeitspaket = ein Pull Request.
- Vor Codeänderungen Konzept und betroffene Architektur-/Testdokumente aktualisieren.
- CI-Regeln und bestehende Architektur nicht stillschweigend lockern.
- Phase- und Scope-Grenzen aus `CLAUDE.md` und `docs/production/roadmap.md` bleiben gültig.
- Monetarisierung bleibt gemäß bestehender Projektentscheidung bis Phase 5 ohne Code.

## Abnahmekriterien

- [ ] SDKs und externe Abhängigkeiten sind inventarisiert.
- [ ] Netzwerk-, Telemetrie- und Speicherpfade sind nachvollziehbar dokumentiert.
- [ ] Offline-Abnahme auf einem echten iPhone ist mit Build und iOS-Version protokolliert.
- [ ] Gefundene Lücken haben reproduzierbare Tests oder konkrete Folgearbeitspakete.
- [ ] Der bestehende Netzwerk-Guard bleibt aktiv und wird nicht pauschal gelockert.
- [ ] Apple-Datenschutzangaben und Marketingaussagen sind mit den tatsächlichen Datenflüssen abgeglichen.
- [ ] Keine Monetarisierungs- oder Tracking-Implementierung wurde vorgezogen.
