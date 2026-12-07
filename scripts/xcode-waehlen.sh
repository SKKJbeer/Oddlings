#!/usr/bin/env bash
# Wählt das neueste Xcode auf dem Läufer und bricht ab, wenn dessen iOS-SDK
# älter ist, als Apple beim Hochladen verlangt (D-400).
#
# Geprüft wird das SDK, nicht die Xcode-Nummer: Xcode 26.3 brachte das
# iOS-26.2-SDK mit, und Apple misst am SDK (ITMS-90725 zu Bau 97). Ab April 2027
# nimmt Apple nur noch Bauten mit dem iOS-27-SDK an. Ein älteres SDK übersetzt
# sauber und fällt erst beim Hochladen auf, deshalb prüfen CI und TestFlight
# mit demselben Skript: Der Simulatorbau prüft dasselbe SDK, das hochgeladen wird.
set -euo pipefail
MIN_SDK="${MIN_SDK:-27}"
beste=""; bestev=""
for app in /Applications/Xcode*.app; do
  [ -d "$app" ] || continue
  v=$(defaults read "$app/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo 0)
  if [ -z "$bestev" ] || [ "$(printf '%s\n%s\n' "$bestev" "$v" | sort -V | tail -1)" = "$v" ]; then
    bestev="$v"; beste="$app"
  fi
done
[ -n "$beste" ] || { echo "::error::Kein Xcode auf dem Läufer."; exit 1; }
sudo xcode-select -s "$beste/Contents/Developer"
sdk=$(xcrun --sdk iphoneos --show-sdk-version)
echo "Gewählt: $beste ($bestev), iOS-SDK $sdk"
xcodebuild -version
if [ "${sdk%%.*}" -lt "$MIN_SDK" ]; then
  echo "::error::Xcode $bestev bringt das iOS-SDK $sdk, Apple verlangt $MIN_SDK oder neuer. In runs-on das Bild xcode-$MIN_SDK (oder neuer) nehmen."
  exit 1
fi
