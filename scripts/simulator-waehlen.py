#!/usr/bin/env python3
"""Wählt den iPhone-Simulator für CI-Bau, UI-Tests und Probelauf (D-403).

Liest `xcrun simctl list devices available -j` von stdin und gibt die UDID aus.

Genommen wird ein gewöhnliches, nummeriertes iPhone („iPhone 18 Pro“) der neuesten
iOS-Laufzeit: Pro vor Grundmodell, Max, Plus, Air, e und Mini nur als Rückfall.
Seit Xcode 27 steht in der Liste auch ein „iPhone Duo“ mit zwei Bildschirmen. Das
alte „erstes iPhone“ hat es genommen, und `simctl io screenshot` brach ab, weil es
zwischen zwei Bildschirmen nicht wählen kann. Ein Gerät mit Sonderform würde auch
die UI-Tests und den Kontaktabzug auf einem Format laufen lassen, das kein Spieler
vor sich hat.
"""
import json
import re
import sys

NUMMERIERT = re.compile(r"^iPhone (\d+)(?: (Pro|Pro Max|Plus|Max|Air|e|mini))?$")
RANG = {"Pro": 0, None: 1, "Pro Max": 2, "Plus": 3, "Max": 3, "Air": 4, "e": 5, "mini": 6}


def laufzeit(schluessel):
    # com.apple.CoreSimulator.SimRuntime.iOS-27-2 → (27, 2); als Zahl, nicht als Text,
    # damit iOS-27-10 hinter iOS-27-9 liegt.
    zahlen = re.findall(r"\d+", schluessel.split("iOS", 1)[-1])
    return tuple(int(z) for z in zahlen)


def waehle(daten):
    geraete = daten["devices"]
    for schluessel in sorted((k for k in geraete if "iOS" in k), key=laufzeit, reverse=True):
        kandidaten = []
        for dev in geraete[schluessel]:
            treffer = NUMMERIERT.match(dev["name"])
            if treffer:
                kandidaten.append((-int(treffer.group(1)), RANG[treffer.group(2)], dev["name"], dev["udid"]))
        if kandidaten:
            return min(kandidaten)
    return None


def main():
    wahl = waehle(json.load(sys.stdin))
    if wahl is None:
        sys.exit("kein gewöhnliches iPhone-Simulatorgerät gefunden")
    print(f"Gewählt: {wahl[2]}", file=sys.stderr)
    print(wahl[3])


if __name__ == "__main__":
    main()
