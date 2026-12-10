#!/usr/bin/env python3
"""Wartet vor den UI-Tests, bis der Mac zur Ruhe kommt (D-474).

Anlass (PR #172, Lauf 48485982665): Der erste UI-Fall eines Shards startete
gleich nach dem Bauen der Tests, auf einem frisch hochgefahrenen Simulator. Die
Last lag bei 500 bis 700, der Start der App dauerte 82 s, die App rechnete nicht
(0 % CPU), und dann riss die Verbindung ab. Grüne Läufe hatten 300 bis 420.

Liest `sysctl -n vm.loadavg` alle INTERVALL Sekunden und endet, sobald die
Ein-Minuten-Last unter GRENZE liegt, spätestens nach HOECHSTENS Sekunden. Endet
nie mit einem Fehler: Ein ungeduldiger Lauf ist besser als ein ausgefallener,
und die Zeile im Protokoll sagt, mit welcher Last die Tests begannen.

    python3 scripts/simulator-ruhe.py [--grenze 300] [--hoechstens 420]
"""
import argparse, subprocess, sys, time


def einminutenlast(zeile):
    """`{ 697.16 483.70 246.21 }` -> 697.16; None, wenn die Zeile nicht passt."""
    teile = zeile.replace("{", " ").replace("}", " ").split()
    try:
        return float(teile[0])
    except (IndexError, ValueError):
        return None


def warte(lies, schlafe, grenze, hoechstens, intervall):
    """Gibt (ruhig, letzte Last, gewartete Sekunden) zurück."""
    gewartet = 0.0
    last = None
    while True:
        last = lies()
        if last is not None and last < grenze:
            return True, last, gewartet
        if gewartet >= hoechstens:
            return False, last, gewartet
        schlafe(intervall)
        gewartet += intervall


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--grenze", type=float, default=300.0)
    p.add_argument("--hoechstens", type=float, default=420.0)
    p.add_argument("--intervall", type=float, default=15.0)
    a = p.parse_args()

    def lies():
        aus = subprocess.run(["sysctl", "-n", "vm.loadavg"], capture_output=True, text=True).stdout
        wert = einminutenlast(aus)
        print(f"Last {wert}", flush=True)
        return wert

    ruhig, last, gewartet = warte(lies, time.sleep, a.grenze, a.hoechstens, a.intervall)
    if ruhig:
        print(f"Ruhig nach {gewartet:.0f} s: Last {last} unter {a.grenze:.0f}")
    else:
        print(f"::warning::Nach {gewartet:.0f} s noch Last {last} (Grenze {a.grenze:.0f}); die UI-Tests beginnen trotzdem")
    return 0


if __name__ == "__main__":
    sys.exit(main())
