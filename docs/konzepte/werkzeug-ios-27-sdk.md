# Werkzeug: Bau mit Xcode 27 und dem iOS-27-SDK

**Stand:** 07.12.2026 · **Version:** 0.69.1 · **Bau 98 VALID** (ohne ITMS-90725) · **Entscheidungen:** D-400 bis D-404

## Anlass

Apple meldete zu Bau 97 (0.69.0) **ITMS-90725**: „This app was built with the iOS 26.2
SDK. Starting April 2027, iOS and iPadOS apps must be built with the iOS 27 SDK or later,
included in Xcode 27 or later.“ Die Lieferung ging durch, ab April 2027 würde sie
abgelehnt. Der TestFlight-Lauf lief auf `macos-15`, `scripts/xcode-waehlen.sh` wählte dort
das neueste Xcode (26.3) und prüfte nur „Xcode ≥ 26“. Xcode 26.3 bringt aber das
iOS-26.2-SDK mit: Die Prüfung sah die falsche Zahl.

## Ziel

Jeder Bau, der Apple erreicht, und jeder Bau, der ihn in der CI vorher prüft, nutzt das
iOS-27-SDK. Fällt das SDK unter die Grenze, scheitert der Lauf in der ersten Minute mit
klarer Meldung, nicht erst als Mail von Apple.

## Umfang

| Teil | Änderung |
|---|---|
| `ci.yml` (`iphone`, UI-Shards, `simulator-validation`) und `testflight.yml` | `runs-on: xcode-27` statt `macos-15` |
| `scripts/xcode-waehlen.sh` | wählt weiter das neueste Xcode, prüft aber das **iOS-SDK** (`xcrun --sdk iphoneos --show-sdk-version`) gegen `MIN_SDK` (27) |
| `scripts/regeln-pruefen.sh` | jeder `runs-on` ist `ubuntu-*` oder `xcode-27`+, `MIN_SDK` ≥ 27, jeder Ablauf mit `xcodebuild` ruft vorher das Auswahlskript |
| `scripts/simulator-waehlen.py` (neu) | eine Stelle für die Simulatorwahl der drei macOS-Jobs, Tests in `scripts/tests` |
| `project.yml` | `MARKETING_VERSION` 0.69.1; Deployment-Target bleibt iOS 17.0 |

Nicht im Umfang: Linux-Job `core-linux` (eigenes Swift für Linux, kein Apple-SDK).

## Architektur und Bedienentscheidungen

- **D-400 · Bild nach Xcode, nicht nach macOS.** GitHub führt Xcode 27 seit 16.10.2026
  allgemein verfügbar als eigenes Bild `xcode-27` (macOS 27, nur Apple Silicon). Das Bild
  `macos-26` bleibt bei Xcode 26.x und hilft nicht. Wir nehmen `xcode-27` und heben beim
  nächsten Pflicht-SDK Label und `MIN_SDK` gemeinsam (die Regelprüfung verlangt beides).
- **D-401 · Prüfen, was Apple misst.** Grenze ist das SDK, nicht die Xcode-Nummer
  (26.3 ↔ 26.2 war genau die Lücke). CI und TestFlight rufen dasselbe Skript, damit die
  CI das SDK prüft, das später hochgeladen wird.
- **D-402 · Deployment-Target bleibt iOS 17.0.** Xcode 27 baut weiter für iOS 17; ein
  höheres Ziel würde Geräte ausschließen und ist eine Produktentscheidung. Sollte Xcode 27
  ein Ziel unter iOS 17 je verweigern, kommt es als Karte an Steffen, nicht stillschweigend.

- **D-403 · Ein gewöhnliches iPhone als Simulator.** Die Laufzeit iOS 27 bringt ein
  „iPhone Duo“ mit zwei Bildschirmen, und es stand in der Liste vorn. Die alte Wahl „erstes
  iPhone“ nahm es; `simctl io screenshot` brach im Probelauf ab („Cannot choose between 2
  displays“). Jetzt nimmt `scripts/simulator-waehlen.py` das neueste nummerierte iPhone,
  Pro vor Grundmodell, Sonderformen nur als Rückfall. Gleiche Wahl in Bau, UI-Tests und
  Probelauf, wie bisher.
- **D-404 · Clip im Kontaktabzug ist Beiwerk.** Unter iOS 27 hing die Videoaufnahme in
  Mission 2 länger als 15 s beim Schreiben und wurde hart beendet; der Simulator blieb danach
  „busy“, die nächste Aufnahme endete sofort, und `kill -INT` auf den schon beendeten Vorgang
  brach den Schritt ab. Jetzt 30 s zum Schreiben, `kill` tolerant, fehlender Clip als Warnung.
  Bilder und Messungen bleiben Pflicht.

## Sicherheit

Keine neuen Geheimnisse, keine neuen fremden Actions. Das Bild stellt GitHub selbst.
Der TestFlight-Ablauf behält `concurrency` ohne Abbruch (Zertifikat und Profil werden
weiter am Ende gelöscht).

## Risiken

- Neuer Swift-Compiler in Xcode 27: neue Warnungen oder Fehler unter Swift 6. Behoben wird
  im selben PR.
- Neue Simulator-Laufzeit iOS 27: Zeiten der UI-Tests und Leistungsprobe können sich
  verschieben. Neue Gerätetypen (Duo) fängt D-403 ab.
- Kapazität des neuen Bilds: Läufe können „not acquired“ abbrechen; dann einmal
  `rerun-failed-jobs`.

## Testplan

1. `scripts/regeln-pruefen.sh` grün; Gegenprobe rot mit `runs-on: macos-15` und mit
   `MIN_SDK=26` (beide gesehen).
2. `scripts/tests/test_simulator_waehlen.py`: Duo vorn in der Liste → Pro wird gewählt (alte
   Logik wählt das Duo, rot gesehen).
3. PR-CI: `iphone` (Debug, Release, Probelauf), UI-Shards und `simulator-validation` grün
   auf `xcode-27`, im Log „iOS-SDK 27.x“.
4. Nach dem Merge: TestFlight-Lauf, im Log kein ITMS-90725, „Bau N: VALID“.
