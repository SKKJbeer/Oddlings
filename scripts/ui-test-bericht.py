#!/usr/bin/env python3
"""Bericht über einen Lauf der UI-Tests (D-514).

Liest das Protokoll von `xcodebuild test` (Datei oder stdin) und schreibt Markdown:
die langsamsten Fälle und jeden Ausfall mit seiner Art. Optional wertet es die
Lastprobe aus, die die CI während des Laufs schreibt (`--last`).

Die Art eines Ausfalls entscheidet, wo man sucht:
- **Infrastruktur**: App startet oder endet nicht, Abfrage läuft in die Zeit,
  Testläufer stürzt ab. Ursache liegt im Simulator oder in einer ausgelasteten App.
- **Hänger**: ein Fall überschritt seine Zeitgrenze (D-517); im Ergebnisbündel
  liegt ein Spindump der App.
- **Prüfung**: eine Zusicherung des Tests hielt nicht. Ursache liegt im Test oder
  in der App, auch wenn sie nur zufällig auftritt.

Zufällige Ausfälle wurden vor D-510 einfach neu angestoßen. Mit diesem Bericht
steht in jedem Lauf, welche Art es war; Wiederholen der Tests ist verboten (D-515).
"""
import argparse
import re
import statistics
import sys

FALL = re.compile(r"Test Case '-\[(\S+) (\S+)\]' (passed|failed) \((\d+(?:\.\d+)?) seconds\)")
FEHLER = re.compile(r"error: -\[(\S+) (\S+)\] : (.*)$")
LAEUFER = re.compile(r"encountered an error \((.*)\)")

INFRASTRUKTUR = (
    "Failed to launch",
    "Failed to terminate",
    "has not loaded accessibility",
    "Timed out while evaluating UI query",
    "Failed to get matching snapshots",
    "does not have a process ID",
    "test runner crashed",
    "Lost connection",
    "failed to scroll to visible",
)


# Ab dieser Lücke (s) zwischen zwei Lastproben gilt der Läufer als stillstehend (D-519).
STILLSTAND = 60


def art(meldung):
    if "exceeded execution time allowance" in meldung:
        return "Hänger"
    return "Infrastruktur" if any(m in meldung for m in INFRASTRUKTUR) else "Prüfung"


def lies(zeilen):
    faelle, fehler, laeufer = [], [], []
    for zeile in zeilen:
        if m := FALL.search(zeile):
            faelle.append((m.group(1).split(".")[-1], m.group(2), m.group(3), float(m.group(4))))
        elif m := FEHLER.search(zeile):
            fehler.append((m.group(1).split(".")[-1], m.group(2), m.group(3).strip()))
        elif m := LAEUFER.search(zeile):
            laeufer.append(m.group(1))
    return faelle, fehler, laeufer


def lastprobe(zeilen):
    """Zeilen `zeit last app_cpu`; liefert (Proben, mittlere Last, mittlere und höchste App-CPU,
    längste Lücke zwischen zwei Proben in Sekunden).

    Die Probe schreibt alle 10 s. Eine viel längere Lücke heißt: der Läufer selbst stand
    still (D-519), und ein Ausfall in dieser Zeit liegt nicht an Test oder App."""
    lasten, cpus, zeiten = [], [], []
    for zeile in zeilen:
        teile = zeile.split()
        if len(teile) != 3:
            continue
        try:
            zeit, last, cpu = float(teile[0]), float(teile[1]), float(teile[2])
        except ValueError:
            continue
        zeiten.append(zeit)
        lasten.append(last)
        cpus.append(cpu)
    if not lasten:
        return None
    luecke = max((b - a for a, b in zip(zeiten, zeiten[1:])), default=0.0)
    return len(lasten), statistics.mean(lasten), statistics.mean(cpus), max(cpus), luecke


def bericht(faelle, fehler, laeufer, last=None, langsamste=8):
    zeilen = []
    if faelle:
        dauer = sum(f[3] for f in faelle)
        zeilen.append(f"{len(faelle)} Fälle, {dauer / 60:.1f} min, Mittel {dauer / len(faelle):.0f} s je Fall")
        zeilen.append("")
        zeilen.append("| Langsamste Fälle | s |")
        zeilen.append("|---|---:|")
        for klasse, name, _, sekunden in sorted(faelle, key=lambda f: -f[3])[:langsamste]:
            zeilen.append(f"| {klasse}.{name} | {sekunden:.0f} |")
    if fehler or laeufer:
        zeilen.append("")
        zeilen.append("| Ausfall | Art | Meldung |")
        zeilen.append("|---|---|---|")
        for klasse, name, meldung in fehler:
            kurz = meldung.replace("|", "/")[:160]
            zeilen.append(f"| {klasse}.{name} | {art(meldung)} | {kurz} |")
        for meldung in laeufer:
            zeilen.append(f"| Testläufer | Infrastruktur | {meldung.replace('|', '/')[:160]} |")
    if last:
        proben, mittel, cpu, spitze, luecke = last
        zeilen.append("")
        zeilen.append(f"Last während der Tests: {proben} Proben, Systemlast Ø {mittel:.1f}, "
                      f"App-CPU Ø {cpu:.0f} %, höchstens {spitze:.0f} %, längste Lücke {luecke:.0f} s")
        if luecke > STILLSTAND:
            zeilen.append(f"**Läufer stand still:** {luecke:.0f} s ohne Probe (geplant alle 10 s). "
                          "Ein Ausfall in dieser Zeit ist Infrastruktur, nicht Test oder App (D-519).")
    return "\n".join(zeilen)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("protokoll", nargs="?")
    parser.add_argument("--last")
    args = parser.parse_args()
    quelle = open(args.protokoll, errors="replace") if args.protokoll else sys.stdin
    faelle, fehler, laeufer = lies(quelle)
    last = None
    if args.last:
        try:
            with open(args.last, errors="replace") as datei:
                last = lastprobe(datei)
        except OSError:
            last = None
    print(bericht(faelle, fehler, laeufer, last))


if __name__ == "__main__":
    main()
