# Avatar-Porträt-Pilot – Entstehung

**Datum:** 03.12.2026  
**Status:** Art-Pilot / Auswahlvorlage, nicht als finale Ingame-Assets freigegeben.  
**Zielstil:** `docs/art/art-direction.md` – Muster A „Stylized 3D“.

## Vier Richtungen

| Kennung | Volk | Rolle | Bildidee |
|---|---|---|---|
| dwarf-1 | Zwerge | Krieger / Anführer | Roter Vollbart, Bronze-Eisen-Rüstung, markante Stirnplatte |
| dwarf-2 | Zwerge | Handwerkerin | Kupferrote Zöpfe, Sommersprossen, Werkzeuggoggles, Lederrüstung |
| elf-1 | Elfen | Waldläuferin | Silberhaar, grüner Blätterumhang, Smaragdschmuck |
| elf-2 | Elfen | Arkanist | Dunkles violettes Haar, Amethystdiadem, blau-violette Robe |

## Generierungsbriefing

Vier gleich große Brustporträts als 2×2-Kontaktbogen. Einheitliche Kamera, Kopfgröße, Perspektive und Licht. Stylized 3D, gemalte Oberflächen, gedrungene plastische Formen, satte Farben, dunkle Kontur, warmes Kantenlicht von oben links. Gesicht und Silhouette müssen im runden 40-px-Badge erkennbar bleiben. Keine Schrift, Logos oder UI. Ruhiger dunkler teal/grüner Hintergrund.

## Vorläufige Zuordnung

- `dwarf-1` → `portrait_dwarf-1`
- `dwarf-2` → `portrait_dwarf-2`
- `elf-1` → `portrait_elf-1`
- `elf-2` → `portrait_elf-2`

Die vorhandenen Kennungen `dwarf-3` und `elf-3` bleiben bis zu einer eigenen Produktion unverändert.

## Produktionsprüfung vor App-Integration

- Einzelbilder aus dem Kontaktbogen sauber trennen; keine Naht in der Mitte übernehmen.
- Kopf-/Schulter-Crop und runde Maske in der tatsächlichen SwiftUI-Ansicht prüfen.
- Gegen die Fortress-Avatar-Referenz und den Asset-Vertrag prüfen.
- Bei Freigabe auf mindestens 512×512 px exportieren, Dateigröße optimieren und in die vorhandenen Asset-Catalog-Imagesets legen.
- Die aktuelle Kontaktbogen-Generierung ist ein Konzeptnachweis. Die finale Pipeline soll dem lokalen Grafik-Workflow aus der Art-Direction folgen; Prompts/Seeds und Nachbearbeitung dokumentieren.
- KI-generierte Grafiken benötigen vor Veröffentlichung eine menschliche Stil- und Qualitätsprüfung. KI-Bilder sind kein exklusiver Schutz für die Figuren.

## Noch offen

Der Kontaktbogen liegt als Arbeitsdatei in der Unterhaltung vor. Die vier separaten Bilddateien sind noch nicht in diesem Repository committed. Die GitHub-Schreibschnittstelle in diesem Arbeitsschritt kann UTF-8-Dateien und Git-Objekte schreiben, aber keine lokale Binärdatei direkt als Upload-Quelle übernehmen. Daher werden keine nicht vorhandenen Asset-Dateien oder erfolgreichen Uploads behauptet.
