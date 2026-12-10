#!/usr/bin/env bash
# Prüft Architektur- und Sicherheitsregeln, die kein Compiler sieht.
# Läuft in der CI (Job „regeln") und lokal: scripts/regeln-pruefen.sh
# Jede Regel hier hat einen Grund in CLAUDE.md; wer eine lockert, trägt das
# dort und im Entscheidungsprotokoll ein.
set -uo pipefail
cd "$(dirname "$0")/.."

fehler=0
melde() { echo "✗ $1"; fehler=1; }

CORE=Packages/OddlingsCore/Sources

# Regel 1: Die Simulation importiert nur Foundation. Ein Apple-Rahmenwerk dort
# würde Linux-Tests und Wiederholbarkeit kosten.
treffer=$(grep -rnE '^\s*(@testable\s+)?import\s+' "$CORE/OddlingsCore" | grep -vE 'import\s+Foundation\s*$')
[ -n "$treffer" ] && melde "Simulation importiert mehr als Foundation:
$treffer"
# Labor und Kommandozeile (P2-6b) dürfen zusätzlich die eigenen Module des Pakets
# laden, sonst nichts: Sie rechnen dieselbe Simulation und laufen in der Linux-CI.
treffer=$(grep -rnE '^\s*(@testable\s+)?import\s+' "$CORE" --include='*.swift' | grep -v "^$CORE/OddlingsCore/" \
  | grep -vE 'import\s+(Foundation|OddlingsCore|OddlingsLab)\s*$')
[ -n "$treffer" ] && melde "Labor importiert mehr als Foundation und das eigene Paket:
$treffer"

# Regel 6: kein Uhrzeit-, Zufalls- oder Umgebungszugriff in der Simulation.
# Sonst laufen zwei Geräte mit gleichem Startwert auseinander.
treffer=$(grep -rnE 'Date\(|Date\.now|\.random\(|SystemRandomNumberGenerator|UUID\(|ProcessInfo|UserDefaults|URLSession|DispatchQueue|Thread\.' "$CORE")
[ -n "$treffer" ] && melde "Nicht deterministischer Zugriff in der Simulation:
$treffer"

# MVP ist offline (CLAUDE.md, Scope-Verbot): kein Netzcode in der App.
treffer=$(grep -rnE 'URLSession|NWConnection|URLRequest|WKWebView' App Packages 2>/dev/null)
[ -n "$treffer" ] && melde "Netzcode gefunden (MVP ist offline):
$treffer"

# Geheimnisse gehören in GitHub-Secrets, nie ins Repository.
treffer=$(git ls-files | grep -iE '\.(p8|p12|pfx|mobileprovision|cer|pem|key)$|(^|/)\.env$')
[ -n "$treffer" ] && melde "Schlüssel- oder Zertifikatsdatei eingecheckt:
$treffer"
treffer=$(git grep -nIE -- '-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16}|ghp_[0-9A-Za-z]{36}|github_pat_[0-9A-Za-z_]{40,}' -- ':!scripts/regeln-pruefen.sh')
[ -n "$treffer" ] && melde "Möglicher Schlüssel im Quelltext:
$treffer"

# Abläufe: knappe Rechte, und fremde Actions nur an einem festen Commit.
# Eine Action an einer Marke wie @v3 kann ihr Besitzer jederzeit austauschen,
# und sie sieht die Secrets des Laufs.
for wf in .github/workflows/*.yml; do
  grep -qE '^permissions:' "$wf" || melde "$wf: keine Rechte auf oberster Ebene festgelegt"
  while IFS= read -r zeile; do
    ziel=$(echo "$zeile" | sed -E 's/.*uses:\s*//; s/\s+#.*//')
    case "$ziel" in
      actions/*|./*) ;;
      *@*) [[ "${ziel##*@}" =~ ^[0-9a-f]{40}$ ]] || melde "$wf: $ziel nicht an einen Commit gebunden" ;;
      *) melde "$wf: $ziel ohne Version" ;;
    esac
  done < <(grep -E '^\s*-?\s*uses:' "$wf")
done

# Schriften nur mit Lizenz und Herkunft (CLAUDE.md, Sicherheit; D-032). Eine
# Schriftdatei ohne Eintrag in ENTSTEHUNG.md ist eine Fremddatei unbekannter Herkunft.
while IFS= read -r schrift; do
  ordner=$(dirname "$schrift")
  name=$(basename "$schrift")
  [ -f "$ordner/ENTSTEHUNG.md" ] || { melde "$schrift: ENTSTEHUNG.md fehlt im Ordner"; continue; }
  grep -q "\`$name\`" "$ordner/ENTSTEHUNG.md" || melde "$schrift: nicht in $ordner/ENTSTEHUNG.md verzeichnet"
  ls "$ordner"/OFL*.txt >/dev/null 2>&1 || melde "$schrift: keine Lizenzdatei (OFL*.txt) daneben"
done < <(git ls-files -co --exclude-standard -- '*.ttf' '*.otf')

# Eine Haut für alle Holzflächen (R2-4, U6): Tafeln und Zeilen nehmen `WoodSkin`,
# `woodPanel` oder `woodCard` aus UITheme.swift. Eigene Holzflächen liefen fünfmal
# auseinander, und die großen Tafeln blieben flaches Braun ohne Licht.
if git grep -nE '\.fill\(LinearGradient\(colors: \[UITheme\.woodFace' -- 'App/*.swift' ':!App/UI/UITheme.swift' >/dev/null; then
  git grep -nE '\.fill\(LinearGradient\(colors: \[UITheme\.woodFace' -- 'App/*.swift' ':!App/UI/UITheme.swift'
  melde "Eigene Holzfläche statt WoodSkin/woodCard (R2-4)"
fi

# Doku wächst mit jeder Auslieferung (D-067). Was sich prüfen lässt, prüfen wir:
# Die neueste Version steht im Stand von CLAUDE.md, in status.md und in der Roadmap,
# und die Architektur kennt jeden App-Ordner und jede Kerndatei. Sonst beschreiben
# die Dokumente einen Stand, den es nicht mehr gibt (so geschehen bis 0.12.0).
version=$(grep -m1 -oE '^## [0-9]+\.[0-9]+\.[0-9]+' CHANGELOG.md | cut -c4-)
if [ -z "$version" ]; then
  melde "CHANGELOG.md: keine Version gefunden"
else
  for doku in CLAUDE.md docs/production/status.md docs/production/roadmap.md; do
    grep -qF "$version" "$doku" || melde "$doku: neueste Version $version aus dem CHANGELOG fehlt (D-067)"
  done
fi
ARCH=docs/technical/architecture.md
while IFS= read -r ordner; do
  grep -qF "$(basename "$ordner")/" "$ARCH" || melde "$ARCH: Ordner $ordner fehlt (§5/§6, D-067)"
done < <(git ls-files -co --exclude-standard -- 'App/*.swift' | xargs -n1 dirname | sort -u | grep -v '^App$')
while IFS= read -r datei; do
  grep -qF "$(basename "$datei")" "$ARCH" || melde "$ARCH: Kerndatei $datei fehlt (§5, D-067)"
done < <(git ls-files -co --exclude-standard -- "$CORE/OddlingsCore/*.swift")

# Apple misst Uploads am iOS-SDK (ITMS-90725, D-400): Jeder macOS-Job läuft auf
# dem Bild xcode-27, und das Auswahlskript verlangt mindestens dieses SDK. Ein
# Job auf einem älteren Bild baut grün und wird erst beim Hochladen gewarnt.
treffer=$(grep -nE '^\s*runs-on:' .github/workflows/*.yml | grep -vE 'runs-on:\s*(ubuntu-[a-z0-9.]+|xcode-(2[7-9]|[3-9][0-9])(-xlarge)?)\s*$')
[ -n "$treffer" ] && melde "macOS-Job nicht auf dem Bild xcode-27 (D-400):
$treffer"
grep -qE '^MIN_SDK="\$\{MIN_SDK:-(2[7-9]|[3-9][0-9])\}"' scripts/xcode-waehlen.sh \
  || melde "scripts/xcode-waehlen.sh verlangt nicht mindestens das iOS-27-SDK (D-400)"
for wf in .github/workflows/*.yml; do
  if grep -q 'xcodebuild' "$wf" && ! grep -q 'scripts/xcode-waehlen.sh' "$wf"; then
    melde "$wf ruft xcodebuild, ohne vorher scripts/xcode-waehlen.sh (D-400)"
  fi
done

# Jeder End-zu-End-Fall erbt von E2ETestCase (D-512): Dort endet die App nach
# jedem Test. Eine Klasse direkt auf XCTestCase nimmt ihre laufende Mission in
# den nächsten Test mit, und der scheitert zufällig an „Failed to terminate“.
treffer=$(grep -nE '^\s*(final )?class [A-Za-z0-9_]+: XCTestCase' AppUITests/*.swift | grep -v 'AppUITests/E2ETestCase.swift')
[ -n "$treffer" ] && melde "UI-Testklasse erbt nicht von E2ETestCase (D-512):
$treffer"

# Kein Wiederholen roter Tests als Abhilfe (D-515): Wer zufällig rote Tests
# wiederholt, sieht nie mehr, dass sie zufällig rot sind.
if grep -nE 'retry-tests-on-failure|test-iterations' .github/workflows/*.yml; then
  melde "UI-Tests werden wiederholt statt stabilisiert (D-515)"
fi

# Dokumente verweisen aufeinander statt sich zu wiederholen. Ein toter Verweis
# macht eine Entscheidung unauffindbar.
# Konfliktmarken: #52 und #53 haben sie am 01.11.2026 unbemerkt auf main gebracht.
if git grep -nIE '^(<<<<<<<|>>>>>>>) ' -- . ':!scripts/regeln-pruefen.sh' >/dev/null; then
  git grep -nIE '^(<<<<<<<|>>>>>>>) ' -- . ':!scripts/regeln-pruefen.sh'
  melde "Konfliktmarken in eingecheckten Dateien"
fi

python3 scripts/links-pruefen.py || melde "Tote Verweise oder doppelte Entscheidungsnummern (siehe oben)"

if [ "$fehler" -eq 0 ]; then
  echo "✓ Architektur- und Sicherheitsregeln eingehalten"
fi
exit "$fehler"
