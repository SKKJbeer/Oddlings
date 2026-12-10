#!/usr/bin/env python3
"""Nimmt den Kontaktabzug im Simulator auf (A-1, D-145, D-540 bis D-543):
jede Mission mit Datei in der Vorführung, fünf Bildschirmfotos an festen
Abständen und die Messung der App. Die Blätter setzt danach kontaktabzug.py.

Aufruf: kontaktabzug-aufnehmen.py <udid> <ausgabeordner>
Schreibt <ausgabeordner>/<knoten>/bild-1.png … bild-5.png und
kontaktabzug-<mission>.json, dazu <ausgabeordner>/zeiten.md mit der Dauer je
Mission. Fehlende Bilder oder Messungen melden sich als ::warning::, der Abzug
ist zum Ansehen; hart prüfen die App-Tests. Rückgabe 0.

Bis 0.89.x lief das als Schleife in ci.yml, mit einem Clip je Mission über
`simctl io recordVideo`. Der Clip kam in keiner Mission an, aber die Aufnahme
lief im Simulator weiter: im Lauf 48480862408 lag eine einzige halb geschriebene
Datei von über 700 MB im Artefakt (4 GB insgesamt), und der Abzug brauchte
32 der 47 Minuten des Jobs (D-540). Deshalb hier kein Video mehr.
"""
from __future__ import annotations

import glob
import json
import subprocess
import sys
import time
from pathlib import Path

APP = "de.skkjbeer.oddlings"
ZEITRAFFER = "3"
# Wartezeit vor jedem Bild in Sekunden. Erstes Bild nach dem Anlaufen, dann alle
# fünf Sekunden; die Zeiten sind dieselben wie vor D-540 ohne den Clip.
ABSTAENDE = (3, 5, 5, 5, 5)
# Ein Bildschirmfoto braucht unter iOS 27 auf dem Läufer 5 bis 15 s. Hängt eines,
# fehlt ein Bild, statt dass der Abzug den ganzen Job aufhält (D-541).
FOTO_HOECHSTENS = 60
BEFEHL_HOECHSTENS = 120
RESSOURCEN = "Packages/OddlingsCore/Sources/OddlingsCore/Resources"
KAMPAGNE = RESSOURCEN + "/Campaign/region-*.json"


def knoten_mit_mission(wurzel: Path = Path(".")) -> list[tuple[str, str]]:
    """Knoten und Kennung der Mission in der Reihenfolge der Regionen. Die App
    benennt ihre Messung nach der Kennung in der Missionsdatei (m1 liegt in
    mvp-mission-01.json und heißt mission-01). Knoten ohne Missionsdatei
    (P3-5, Region 2 in Arbeit) haben noch nichts zu zeigen."""
    paare = []
    for datei in sorted(glob.glob(str(wurzel / KAMPAGNE))):
        for knoten in json.load(open(datei))["nodes"]:
            if knoten.get("mission"):
                mission = json.load(open(wurzel / RESSOURCEN / "Balance" / f"{knoten['mission']}.json"))
                paare.append((knoten["id"], mission["mission"]["id"]))
    return paare


def simctl(*args: str, hoechstens: float = BEFEHL_HOECHSTENS) -> bool:
    try:
        return subprocess.run(["xcrun", "simctl", *args], timeout=hoechstens).returncode == 0
    except subprocess.TimeoutExpired:
        return False


def app_daten(udid: str) -> Path:
    ausgabe = subprocess.run(["xcrun", "simctl", "get_app_container", udid, APP, "data"],
                             capture_output=True, text=True, timeout=BEFEHL_HOECHSTENS, check=True)
    return Path(ausgabe.stdout.strip())


def aufnehmen(udid: str, ausgabe: Path, paare: list[tuple[str, str]], schlafen=time.sleep,
              uhr=time.monotonic) -> list[str]:
    ausgabe.mkdir(parents=True, exist_ok=True)
    dokumente = app_daten(udid) / "Documents"
    warnungen: list[str] = []
    zeiten = ["| Mission | Bilder | Messung | Sekunden |", "|---|---|---|---|"]
    for knoten, mission in paare:
        mappe = ausgabe / knoten
        mappe.mkdir(parents=True, exist_ok=True)
        beginn = uhr()
        print(f"{time.strftime('%H:%M:%S')} {knoten}", flush=True)
        # Erst beenden, dann aufräumen: Die App schreibt ihre Messung jede Sekunde.
        # Andersherum schrieb die vorige Mission ihre Datei nach dem Löschen neu,
        # und die nächste Mappe bekam zwei Messungen (Lauf 48480862408, D-542).
        simctl("terminate", udid, APP)
        for alt in dokumente.glob("kontaktabzug-*.json"):
            alt.unlink(missing_ok=True)
        if not simctl("launch", udid, APP, "--demo", "--e2e-knoten", knoten,
                      "--e2e-zeitraffer", ZEITRAFFER, "--kontaktabzug"):
            warnungen.append(f"{knoten}: App startete nicht")
        bilder = 0
        for nummer, warten in enumerate(ABSTAENDE, start=1):
            schlafen(warten)
            ziel = mappe / f"bild-{nummer}.png"
            if simctl("io", udid, "screenshot", str(ziel), hoechstens=FOTO_HOECHSTENS) and ziel.exists():
                bilder += 1
            else:
                warnungen.append(f"{knoten}: Bild {nummer} fehlt")
        messung = dokumente / f"kontaktabzug-{mission}.json"
        if messung.exists():
            (mappe / messung.name).write_bytes(messung.read_bytes())
        else:
            warnungen.append(f"{knoten}: keine Messung")
        zeiten.append(f"| {knoten} | {bilder} | {'ja' if messung.exists() else 'nein'} | {uhr() - beginn:.0f} |")
    simctl("terminate", udid, APP)
    (ausgabe / "zeiten.md").write_text("### Aufnahme je Mission\n\n" + "\n".join(zeiten) + "\n")
    for warnung in warnungen:
        print(f"::warning::Kontaktabzug {warnung}")
    return warnungen


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        sys.exit(__doc__)
    aufnehmen(argv[1], Path(argv[2]), knoten_mit_mission())
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
