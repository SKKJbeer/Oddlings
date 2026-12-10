"""Ganze Kette einer 3D-Figur vom Modell bis in den Atlas (D-552).

    $HOME/bpy/bin/python -I kette.py <figur> [arbeitsordner]

Rendert mit figur.py (512 Pixel), gleicht mit angleichen.py an das Vorbild an und
legt die Bilder mit folge.py in den Atlas; folge.py schreibt dabei die gemessene
Schrittlänge nach App/Battle/gangarten.json. Vorbild und Stärke je Figur stehen in
`kette.json`, damit ein Neurendern aller Gegner (Knie, Boden-Fang) ein Befehl ist
und nicht aus sieben ENTSTEHUNG.md zusammengesucht werden muss.
"""
import json, os, shutil, subprocess, sys

hier = os.path.dirname(os.path.abspath(__file__))
wurzel = os.path.normpath(os.path.join(hier, "..", ".."))
figur = sys.argv[1]
arbeit = sys.argv[2] if len(sys.argv) > 2 else os.path.join("/tmp", "kette", figur)
eintrag = json.load(open(os.path.join(hier, "kette.json")))[figur]
ordner = os.path.join(wurzel, "art", "figuren-3d", figur)
roh, glatt = os.path.join(arbeit, "roh"), os.path.join(arbeit, "glatt")
for d in (roh, glatt):
    shutil.rmtree(d, ignore_errors=True)


def lauf(*befehl, **kw):
    print("›", " ".join(befehl[1:3]), flush=True)
    subprocess.run(befehl, check=True, **kw)


lauf(sys.executable, "-I", os.path.join(hier, "figur.py"), os.path.join(ordner, "modell.glb"),
     os.path.join(ordner, "rig.json"), roh, str(eintrag.get("pixel", 512)), stdout=subprocess.DEVNULL)
lauf(sys.executable, "-I", os.path.join(hier, "angleichen.py"), os.path.join(wurzel, eintrag["vorbild"]),
     roh, glatt, str(eintrag["staerke"]), "0")
for name in os.listdir(roh):
    if name.startswith("gang_"):
        shutil.copy(os.path.join(roh, name), glatt)
lauf(sys.executable, os.path.join(hier, "folge.py"), glatt, figur, wurzel, cwd=hier)
