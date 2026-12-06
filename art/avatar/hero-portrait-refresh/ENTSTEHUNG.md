# Oddlings – Hero portrait refresh

Alle zehn festen Heldenporträts wurden als hochwertige, stilisierte 3D-Charakterrenderings neu erstellt. Eine gemeinsame Fantasy-Art-Direction verbindet ausdrucksstarke Gesichter, klare Silhouetten, sorgfältig ausgearbeitete Materialien und dramatische Lichtkanten; jede Figur hat eine eigene Farbwelt und erkennbare Merkmale. Die quadratischen 1254×1254-JPEGs sind direkt in die Xcode-Asset-Kataloge eingebunden und für den runden Porträtausschnitt der iOS-App komponiert. JPEG-Qualität 90 hält die Assets kompakt, ohne die sichtbaren Details zu verlieren. Die zehn unveränderten PNG-Originale liegen unter `source/`; der unlabeled Kontaktbogen ist `contact-sheet.jpg`.

Die Bilddateien wurden am 06.12.2026 mit dem integrierten ImageGen-Werkzeug erstellt. Als Stilreferenz diente `art/stilmuster/A-stylized3d.png`; die Figurenbeschreibungen unten waren die individuellen Prompt-Kerne. Die PNG-Originale wurden ohne Beschnitt mit JPEG-Qualität 90 in die Laufzeitassets umgewandelt. Byte-Längen, Maße und SHA-256-Prüfsummen stehen in `asset-validation.json`. Die Assets liegen im Repository, sodass sie nicht manuell aus der ChatGPT-iOS-App hochgeladen werden müssen.

| Hero | Asset ID | Art direction |
|---|---|---|
| **Brokk** | `portrait_dwarf-1` | Zwergenwächter mit rotem Runenbart, Eisenkrone und massiver Runenrüstung |
| **Thora** | `portrait_dwarf-2` | Zwergische Schmiedin mit kupferroten Zöpfen, Schmiedebrille und Messingdetails |
| **Durin** | `portrait_dwarf-3` | Runenmeister mit weißem Bart, Saphiranhänger und violettem Runenmantel |
| **Lyra** | `portrait_elf-1` | Waldläuferin mit silberblondem Haar, smaragdgrünem Blätterumhang und Naturzeichen |
| **Faelan** | `portrait_elf-2` | Elfischer Arkanist mit nachtblauem Haar, leuchtenden Augen und Runenrüstung |
| **Miriel** | `portrait_elf-3` | Mondhüterin mit indigoblauem Haar, Mondsichel-Diadem und violettem Licht |
| **Kharvok** | `portrait_dwarf-4` | Endgame-Glutbrecher mit massigem Feuerbart, Magma-Rüstung und glühenden Runen |
| **Nyxara** | `portrait_elf-4` | Endgame-Schattenweberin mit silberdunklem Haar, Schattenkrone und violetter Magie |
| **Brynja** | `portrait_dwarf-5` | Endgame-Schildmaid mit geflochtenem Kupferhaar, Pelzkragen und frostblauem Schildwappen |
| **Aelion** | `portrait_elf-5` | Endgame-Sturmrufer mit silberweißem Haar, Blitzzeichen und saphirblauer Rüstung |
  
Alle stabilen Hero- und Portrait-IDs bleiben unverändert. Die vier Endgame-Freischaltungen bleiben ebenfalls unverändert: Kharvok bei 21 Sternen, Nyxara bei 23, Brynja bei 25 und Aelion bei 27. Die Änderung betrifft ausschließlich die Darstellung – nicht Balance, Skills, Spielstände oder Fortschritt.
