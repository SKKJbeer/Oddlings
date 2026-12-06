# Hero-Portrait-Assets

## Quelle und Verarbeitung

Am 06.12.2026 mit dem integrierten ImageGen-Werkzeug als einzelne Originalbilder erzeugt. Stilreferenz: `art/stilmuster/A-stylized3d.png`. Die PNG-Master sind 1254×1254 px und liegen unter `source/`. Für die iOS-Laufzeit wurden sie ohne Beschnitt als JPEG-Qualität 90 exportiert; die Laufzeitdateien liegen in den genannten Xcode-Imagesets. Dadurch bleiben die App-Assets klein, während die Originale für spätere Überarbeitungen erhalten bleiben.

Der Kontaktbogen `contact-sheet.jpg` zeigt die zehn PNG-Master in einem randlosen 5×2-Raster. Die Reihenfolge läuft links nach rechts, zuerst Zwerge, dann Elfen. Die Detailprüfung mit Byte-Länge, Format, Pixelmaßen und SHA-256 steht in `asset-validation.json`.

## Zuordnung

| Held | stabile Portrait-ID | PNG-Master | iOS-Laufzeitasset |
|---|---|---|---|
| Brokk | `dwarf-1` | `source/portrait_dwarf-1.png` | `App/Assets.xcassets/Avatar/portrait_dwarf-1.imageset/portrait_dwarf-1.jpg` |
| Thora | `dwarf-2` | `source/portrait_dwarf-2.png` | `App/Assets.xcassets/Avatar/portrait_dwarf-2.imageset/portrait_dwarf-2.jpg` |
| Durin | `dwarf-3` | `source/portrait_dwarf-3.png` | `App/Assets.xcassets/Avatar/portrait_dwarf-3.imageset/portrait_dwarf-3.jpg` |
| Kharvok | `dwarf-4` | `source/portrait_dwarf-4.png` | `App/Assets.xcassets/Avatar/portrait_dwarf-4.imageset/portrait_dwarf-4.jpg` |
| Brynja | `dwarf-5` | `source/portrait_dwarf-5.png` | `App/Assets.xcassets/Avatar/portrait_dwarf-5.imageset/portrait_dwarf-5.jpg` |
| Lyra | `elf-1` | `source/portrait_elf-1.png` | `App/Assets.xcassets/Avatar/portrait_elf-1.imageset/portrait_elf-1.jpg` |
| Faelan | `elf-2` | `source/portrait_elf-2.png` | `App/Assets.xcassets/Avatar/portrait_elf-2.imageset/portrait_elf-2.jpg` |
| Miriel | `elf-3` | `source/portrait_elf-3.png` | `App/Assets.xcassets/Avatar/portrait_elf-3.imageset/portrait_elf-3.jpg` |
| Nyxara | `elf-4` | `source/portrait_elf-4.png` | `App/Assets.xcassets/Avatar/portrait_elf-4.imageset/portrait_elf-4.jpg` |
| Aelion | `elf-5` | `source/portrait_elf-5.png` | `App/Assets.xcassets/Avatar/portrait_elf-5.imageset/portrait_elf-5.jpg` |

## Integration

`Contents.json` resolves each existing portrait image name to its JPEG. Portrait IDs, hero unlocks, game state, skills, and progression are unchanged. The source masters, contact sheet, README, and validation manifest are outside the app asset catalogs and are not bundled in the app. Each portrait is a single opaque bust image with its own studio background; it does not provide separate character layers.

Prompt cores and character direction: [ENTSTEHUNG.md](ENTSTEHUNG.md).
