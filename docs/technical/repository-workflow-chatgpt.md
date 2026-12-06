# Repository-Arbeit ohne lokales Setup

**Stand:** 03.12.2026

## Verbindlicher Arbeitsablauf

Oddlings wird für diese Arbeit direkt über die GitHub-Repository-Schnittstelle gepflegt. Es ist kein lokaler Checkout und keine lokale Xcode-Installation auf dem Entwicklergerät erforderlich.

1. Vor Änderungen den aktuellen PR-Head, Branch und CI-Status aus GitHub abrufen.
2. Änderungen als nachvollziehbare Commits auf dem passenden Feature-Branch ablegen.
3. Bei Assets nur Formate verwenden, die der Xcode-Asset-Katalog zuverlässig unterstützt. Für skalierbare Einzelgrafiken in Imagesets PDF verwenden und `preserves-vector-representation` setzen; SVG nicht direkt als normales Image-Set-Asset referenzieren.
4. Nicht referenzierte Zwischenformate aus Imagesets entfernen.
5. CI auf genau dem aktuellen Head prüfen. Für iOS-spezifische Änderungen muss der iPhone-Simulator-Job erfolgreich sein.
6. Erst bei grünen erforderlichen Checks und einem review-fähigen PR den Draft-Status aufheben und mergen. Bei roten oder unklaren Checks nicht mergen.
7. Der TestFlight-Workflow läuft bei Änderungen auf `main` (für relevante App-/Package-/Projektpfade) oder manuell über `workflow_dispatch`. Ein Feature-Branch- oder PR-CI-Lauf erzeugt noch keinen TestFlight-Build.
8. Ein Upload gilt erst dann als verfügbar, wenn Apples Verarbeitung erfolgreich abgeschlossen ist und der Workflow den Build als VALID meldet.

## Transparenzregeln

- Keine Aktion als abgeschlossen melden, bevor GitHub/Apple den Erfolg bestätigt.
- Ein CI-Erfolg ist kein Ersatz für einen visuellen Test auf einem echten Gerät.
- KI-generierte Platzhalter oder technische Vektor-Prototypen nicht als finale AAA-Art freigeben.
- Zugangsdaten und Signaturmaterial niemals in Commits, Logs oder Chat-Ausgaben schreiben.

## CI/CD tokeneffizient begleiten

GitHub Actions verbrauchen Runnerzeit; Codex-Token fallen vor allem beim wiederholten Einlesen von Status und Logs an. Deshalb:

- Pro Lauf den Workflow- und Jobstatus gesammelt abfragen, nicht jeden Job einzeln.
- Zwischen Statusabfragen mindestens drei Minuten warten. Bei unverändertem Status keine erneute Zwischenmeldung senden.
- Erfolgreiche Logs nicht laden. Bei einem Fehler nur den fehlgeschlagenen Job und den relevanten Ausschnitt lesen.
- Nach Merge CI und TestFlight in derselben Statusabfrage verfolgen. Für TestFlight erst nach Upload prüfen, bis Apple `VALID` meldet.
- Keine lokalen Tests parallel zu den maßgeblichen CI-Tests starten, außer der CI-Fehler braucht eine lokale Reproduktion.
- Tests oder Sicherheitsprüfungen nicht allein zur Einsparung von Codex-Token entfernen: Sie verbrauchen keine Codex-Token und schützen die Auslieferung.

## Avatar-Arbeitsplan

- **AV-1:** finale, stilistisch konsistente Porträts einzeln produzieren und visuell abnehmen.
- **AV-2:** kosmetische Slots, Besitz-/Freischaltzustand und Offline-Persistenz modellieren.
- **AV-3:** Garderoben-Vorschau, Ausrüsten und Zurücksetzen implementieren.
- **AV-4:** nachvollziehbare Freischaltungen über Kampagnenfortschritt und Missionserfolge anbinden.

Kosmetik bleibt rein visuell und verändert keine Kampfwerte. Keine Zufallsboxen, Echtgeld-Kosmetik, Werbung oder neue Währung einführen.
