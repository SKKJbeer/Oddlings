# Avatar-Identität: Dein Held. Dein Volk. Deine Legende.

**Status:** Konzept und Art-Pilot · 03.12.2026  
**Branch:** `feature/avatar-identity-customization`  
**Grundlage:** bestehende Entscheidungen D-063 bis D-072 sowie R-5 bis R-7b.  
**Ziel:** Den bereits vorhandenen Avatar von einem Profil mit Porträt, Rang und Ausrüstung zu einer dauerhaft sichtbaren, sammelbaren Heldenidentität weiterentwickeln.

## 1. Leitidee

Der Avatar ist kein steuerbarer Held und greift nicht direkt in den Kampf ein. Er ist die Identität des Spielers in Oddlings: Er steht im Hauptmenü, auf der Kampagnenkarte, im Avatar-Menü und auf der Siegestafel. Mit jedem Fortschritt wird er sichtbarer persönlicher.

**Spielerfantasie:** „Das ist mein Zwerg / meine Elfe. Ich habe ihn gestaltet, mit ihm die Kampagne geschafft und seine Ausrüstung und seinen Look verdient.“

Die bestehende Leitplanke bleibt: keine Werbung, keine Lootboxen, keine Echtgeld-Kosmetik, keine Abos und keine kosmetischen Zufallsbelohnungen. Neue Looks werden durch nachvollziehbare Spielziele freigeschaltet.

## 2. Was bereits existiert

Nicht neu erfinden oder parallel bauen:

- Einmalige Wahl zwischen Zwergen und Elfen beim ersten Spielen.
- Avatarname und eines von drei Porträts je Volk.
- Avatar-Menü mit Rang, Sternfortschritt und Talentwahl.
- Ausrüstung mit drei Plätzen: Banner, Amulett und Siegel.
- Schmiede für Ausrüstungsstufen und Erz.
- Avatar-Badge im Hauptmenü und auf der Karte.

Der aktuelle Porträtkatalog enthält sechs Kennungen. Die SwiftUI-Ansicht kann echte Asset-Bilder anzeigen, fällt aber auf ein Wappen-Platzhaltermotiv zurück, wenn ein Asset fehlt. Der erste Grafik-Pilot muss deshalb echte, konsistente Charakterbilder liefern, nicht nur weitere Kennungen.

## 3. Zielbild: drei Ebenen der Identität

### A. Volk – die Herkunft

**Zum Start spielbar:**

| Volk | Fantasie | Visuelle Handschrift |
|---|---|---|
| Zwerge | Handwerk, Standhaftigkeit, Erfindungsgeist | warme Bronze, Eisen, Leder, kräftige Silhouette, Bärte und Zöpfe |
| Elfen | Präzision, Naturverbundenheit, arkane Eleganz | Waldgrün, Silber, Mondviolett, schlanke Silhouette, spitze Ohren und Naturornamente |

Die Völker bleiben spielmechanisch wie in D-063/R-4 festgelegt. Weitere Völker (z. B. Goblins und Arkanisten) sind spätere Inhaltsentscheidungen und werden nicht für dieses Paket versprochen.

### B. Erscheinung – der eigene Look

Ziel ist eine modulare, aber kontrollierte Personalisierung. Der Spieler soll seinen Helden erkennbar verändern können, ohne dass wir für jede Kombination ein komplett neues Bild malen müssen.

**Geplante kosmetische Slots:**

| Slot | Beispiele | Darstellung |
|---|---|---|
| Porträt / Gesicht | vorhandene Charaktere, später Gesichtsdetails | Hauptbild |
| Frisur / Bart | Zöpfe, Kurzhaar, lange Haare, Bartformen | nur innerhalb des gewählten Volks |
| Kopfschmuck | Kapuze, Helm, Krone, Stirnreif, Goggles | sichtbare Silhouette |
| Kleidung / Rüstung | Waldläufermantel, Schmiedeschürze, Runenrüstung | Schulter-/Brustbereich |
| Emblem | Clanwappen, Runen, Blätter, Mondzeichen | Rahmen oder Brustabzeichen |
| Hintergrund | Zwergenhalle, Waldtempel, Mondlicht-Ruine | Porträthintergrund |
| Titel | z. B. „Wächter der Lichtung“ | Text unter dem Namen |

**Wichtig für die Umsetzung:** Nicht sofort einen freien Charaktereditor mit hunderten Kombinationsmöglichkeiten bauen. Erst einen kleinen, kuratierten Katalog mit wenigen, hochwertig produzierten Varianten je Volk. So bleiben Gesicht, Licht, Perspektive und Stil konsistent.

### C. Ausrüstung – sichtbarer Fortschritt

Die bestehende Ausrüstung (Banner, Amulett, Siegel) bleibt spielmechanisch getrennt von rein kosmetischen Gegenständen.

- Bestehende Ausrüstung liefert weiterhin die bereits beschlossenen kleinen Boni und wird geschmiedet.
- Kosmetische Erscheinungsstücke verändern ausschließlich das Aussehen.
- Eine kosmetische Schmiede darf keine Werte erhöhen.
- Das Avatar-Menü bekommt perspektivisch einen eigenen Reiter **„Erscheinung“** oder **„Garderobe“**; die vorhandenen Reiter bleiben erhalten.

## 4. Freischalten: klare Ziele statt Zufall

Kosmetik wird durch Spielen verdient. Jede Belohnung nennt vorab exakt, was zu tun ist.

Beispiele für Freischaltbedingungen (Vorschläge, Zahlen noch nicht festgelegt):

- Kampagnenfortschritt: Kapitel-/Missionsabschluss.
- Meisterschaft: eine Mission mit drei Sternen abschließen.
- Vielfalt: unterschiedliche Turmrollen erfolgreich kombinieren.
- Volkstradition: eine definierte Anzahl Siege mit dem gewählten Volk.
- Rang: bestimmte Avatar-Ränge erreichen.
- Herausforderung: eine optionale, faire Spielbedingung erfüllen.

**Keine** täglichen Login-Pflichten, künstlichen Zeitlimits, Zufallstruhen, Echtgeldkäufe oder Grind-Pflicht. Wiederholungen dürfen helfen, aber kein kosmetisches Stück darf nur durch endloses Farmen erreichbar sein.

## 5. Erlebnis und UI

### Erstes Spielen

Der bestehende Avatar-Aufbau bleibt der Einstieg. Er wird visuell aufgewertet:

1. Dramatischer, aber ruhiger Hintergrund passend zum Volk.
2. Große Charakterdarstellung statt kleinem Symbol.
3. Volk wählen: zwei große, klar unterscheidbare Karten.
4. Einen der kuratierten Helden wählen.
5. Namen übernehmen oder Vorschlag würfeln.
6. Kurzer Abschlussmoment: Wappen, Name und Held erscheinen gemeinsam.

### Avatar-Menü

- **Linke Seite:** großer Held, Name, Volk, Rang, Sternfortschritt.
- **Rechte Seite:** bestehende Talente, Ausrüstung und Schmiede; später Garderobe.
- Neu freigeschaltete kosmetische Teile erhalten einen klaren „Neu“-Hinweis.
- Ein Gegenstand lässt sich vor dem Anlegen in einer Vorschau ansehen.
- Änderungen sind lokal und offline gespeichert.

### Sichtbarkeit

Die gewählte Erscheinung muss an den wichtigen Stellen wiedererkennbar sein: Hauptmenü, Kampagnenkarte, Avatar-Menü und Siegesmoment. Kleine Badges dürfen vereinfachte Ausschnitte verwenden; die große Darstellung zeigt die volle Qualität.

## 6. Art-Direction und Asset-Vertrag

Die verbindliche Art-Direction aus `docs/art/art-direction.md` bleibt maßgeblich:

- Stylized 3D, gemalte Oberflächen, gedrungene und plastische Formen.
- Kräftige, satte Farben, dunkle Kontur, warmes Kantenlicht.
- Licht von oben links.
- Gesicht und Silhouette müssen auch als kleines rundes Icon lesbar bleiben.
- Keine Schrift, Logos oder UI-Texte in generierten Charakterbildern.
- Keine wechselnde Kamera, Gesichtsproportionen oder Lichtsetzung zwischen Varianten.

### Erster Art-Pilot

Die neue Konzepttafel zeigt vier Richtungen:

1. Zwergen-Krieger / Anführer mit rotem Bart und Bronze-Eisen-Rüstung.
2. Zwergische Handwerkerin mit kupferroten Zöpfen und Werkzeugdetails.
3. Elfen-Waldläuferin mit Kapuze, Silberhaar und Blattornament.
4. Arkan anmutender Elf mit violetten Akzenten und Runenschmuck.

Das sind **Richtungsentwürfe**, keine finalen, freigegebenen Ingame-Assets. Vor Produktion müssen die vier Motive einzeln, quadratisch, mit neutralem Hintergrund und gleicher Kopf-/Schultergröße gerendert und gegen den bestehenden Asset-Vertrag geprüft werden.

### Produktionsanforderungen je Porträt

- Quadratisch, 1:1, Gesicht mittig und rund zuschneidbar.
- Kopf und Schultern vollständig sichtbar; keine wichtigen Details am Rand.
- Einzeln freigestellter oder ruhiger, einfarbiger Hintergrund.
- Einheitliche Perspektive, Brennweite, Licht, Konturstärke und Detailgrad.
- Mindestens 512 × 512 px Master; optimierte App-Assets werden aus dem Master abgeleitet.
- Prompt, Seed, Quelle, Lizenz-/Nutzungsnotiz und Nachbearbeitung in `ENTSTEHUNG.md`.
- Jede Figur muss auch in 40–64 pt noch eindeutig lesbar sein.

## 7. Technische Umsetzung in Etappen

### Paket AV-1 – visuelle Basis (nächster Schritt)

- Konzept und Art-Pilot dokumentieren.
- Vier einzelne Porträts finalisieren und gegen Art-Direction prüfen.
- Bestehende sechs Asset-Katalogeinträge sauber mit echten Bildern versorgen oder bewusst ersetzen.
- Kein SaveGame-Schemawechsel.
- Screenshot-/Kontaktabzug für Avatar-Aufbau, Badge und Avatar-Menü ergänzen.

### Paket AV-2 – Garderobe als Datenmodell

- Rein kosmetische Slots und Gegenstandskatalog definieren.
- Feste Unlock-Bedingungen aus Kampagnenfortschritt ableiten.
- Ausrüstung und Kosmetik strikt getrennt halten.
- Nur kosmetische Auswahl im Avatar-Spielstand speichern; ungültige Kennungen einzeln verwerfen.
- Tests: Besitz, Freischaltung, Anlegen, Neustart, unbekannte Kennung, beide Völker.

### Paket AV-3 – Garderoben-UI

- Vorschau am großen Avatar.
- Slots mit Besitz-/Freischaltstatus.
- Vorschau, Anlegen und Zurücksetzen.
- Neue kosmetische Belohnungen am Avatar-Badge anzeigen.
- UI-Tests für kleinste unterstützte iPhone-Größe und Querformat.

### Paket AV-4 – Freischaltungen und Belohnungen

- Kosmetik an bereits vorhandene Missionsergebnisse und Sternfortschritt koppeln.
- Belohnung auf Ergebnisbildschirm sichtbar machen.
- Keine neue Währung und keine tägliche Pflichtschleife.
- Sicherstellen, dass Region 1 ohne Käufe die vollständige definierte Grundauswahl ermöglicht.

## 8. Nicht-Ziele

- Kein steuerbarer Held und keine Wegfindung/Kampf-KI für den Avatar.
- Keine neuen Völker in diesem Paket.
- Keine Echtgeld-Kosmetik, Werbung, Lootboxen oder Abonnements.
- Keine kosmetischen Werteboni.
- Kein Cloud-Konto und keine Netzwerkabhängigkeit.
- Keine neue Währung nur für Skins.

## 9. Abnahmekriterien

1. Der Avatar sieht wie eine eigenständige Oddlings-Figur aus, nicht wie ein Platzhalter-Wappen.
2. Die Porträts passen stilistisch zur bestehenden Art-Direction und bleiben in kleinen Badges lesbar.
3. Volk und Identität bleiben über Neustarts und alle Kampagnenansichten erhalten.
4. Kosmetik ist rein optisch; bestehende Ausrüstung bleibt der einzige Ausrüstungspfad mit den bereits beschlossenen Boni.
5. Jede Freischaltung hat eine klare, sichtbare Spielbedingung.
6. Alles funktioniert offline und ohne neue SDKs.
7. Keine Änderung an der Kampf-Simulation durch rein kosmetische Auswahl.

## 10. Offene Produktionsentscheidung

Vor AV-2 ist festzulegen, ob die Garderobe auf **2D-Porträt-Layern** (schnell, günstig, gut kontrollierbar) oder auf **vollständigen 3D-Charakteren** (mehr Ausdruck und Animation, deutlich höherer Aufwand) basiert. Empfehlung für Region 1: 2D-Porträt-Layer auf Basis konsistenter Einzelrender; 3D erst, wenn der Avatar tatsächlich in der Spielwelt auftreten soll.
