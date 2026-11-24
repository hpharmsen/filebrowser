---
title: Filebrowser - Plan
type: feat
date: 2026-11-24
topic: filebrowser
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
input_source: file
input_path: docs/initial_plan.md
---

# Filebrowser - Plan

## Goal Capsule

**Objective:** HP komt met een paar toetsaanslagen in de juiste map en doet daar de gangbare file-operaties, zonder Finder te openen.

**Means:** Een native Swift-app voor macOS met een typ-om-te-filteren lijst, een bewerkbare padbalk, een favorietenbalk en een preview pane.

**Product authority:** HP, enige gebruiker. Bron: `docs/initial_plan.md` en de dialoog van 24-11-2026.

**Open blockers:** geen.

## Product Contract

### Summary

Een native macOS-app die Finder vervangt voor dagelijks navigeren. Typen filtert de getoonde map, `/` duikt de bovenste map in, en de gangbare file-operaties zitten onder rechtermuis, sneltoetsen en slepen.

### Key Decisions

- **Typen filtert, de lijst springt.** Staat de focus op het filter, dan versmalt typen de lijst. Staat de focus in de lijst, dan springt de selectie naar het eerste passende item en blijft de lijst compleet. (session-settled: user-directed, gekozen boven "altijd filteren": zo werkt de lijst zoals Finder.) Governs R10, R18.
- **Het filter matcht op het begin van de naam, en pas op een deel als het begin niets geeft.** (session-settled: user-approved, gekozen boven "altijd op een deel": het voorbeeld met `p` en `pr` blijft werken en namen met een datum vooraan zijn toch vindbaar.) Governs R10.
- **Verborgen files verschijnen pas bij een punt.** Geen aparte toggle. (session-settled: user-directed, gekozen boven een toggle met Cmd+Shift+.) Governs R8.
- **Favorieten in een balk boven de lijst, geen zijbalk.** (session-settled: user-directed, gekozen boven een zijbalk.) Governs R26, R27.
- **Kopiëren, plakken, slepen en meerdere windows horen bij de eerste versie.** (session-settled: user-directed.) Governs R39 tot en met R47.
- **Create symlink vraagt waar de link komt.** Het aangeklikte item is het doel. (session-settled: user-directed.) Governs R33.

### Requirements

**Venster en indeling**

- R1. Een window bestaat van boven naar beneden uit de padbalk, de favorietenbalk en daaronder de lijst met rechts ernaast de preview pane.
- R2. De padbalk toont het volledige pad van de getoonde map; elk onderdeel is klikbaar en springt naar die map.
- R3. Het hele pad is als tekst te bewerken; Enter gaat naar het ingevulde pad, en een pad dat niet bestaat geeft een melding en laat de huidige map staan.
- R4. In het bewerkbare pad staat `~` voor de home directory en vult Tab het pad aan tot het langste gedeelde begin van de passende namen.
- R5. De app volgt het uiterlijk van de moderne Finder, inclusief Liquid Glass en licht/donker volgens de systeeminstelling.

**Lijst**

- R6. De lijst toont eerst de directories en daaronder de files, standaard alfabetisch en zonder onderscheid tussen hoofd- en kleine letters.
- R7. Per item staan er de naam met extensie, de wijzigingsdatum als `dd-mm-yyyy HH:MM` en de grootte in KB met een punt als duizendtalscheiding. Een directory krijgt `/` achter de naam, een symlink `@`, en een directory toont geen grootte.
- R8. Items waarvan de naam met een punt begint zijn verborgen, tenzij het filter met een punt begint.
- R9. Een klik op een kolomkop sorteert op die kolom en een tweede klik keert de volgorde om; directories blijven boven de files en de keuze wordt per map onthouden.
- R10. Typen zonder focus in de lijst vult het filter aan: alleen namen die met de getypte tekst beginnen blijven staan, ongeacht hoofd- of kleine letters. Begint geen enkele naam ermee, dan blijven de namen staan die de tekst ergens bevatten.
- R11. Blijft er na filteren niets over, of is de map leeg, dan staat dat als tekst in de lijst.
- R12. Een map waarvoor de rechten ontbreken toont een melding in plaats van een lege lijst.
- R13. De lijst werkt zichzelf bij als de inhoud van de map buiten de app verandert.

**Navigeren met het toetsenbord**

- R14. `/` opent de bovenste directory uit de gefilterde lijst en maakt het filter leeg, zodat doortypen in die map filtert.
- R15. Enter opent het bovenste item uit de gefilterde lijst: een directory wordt de getoonde map, een file opent in zijn standaardprogramma.
- R16. Backspace haalt het laatste teken van het filter weg; bij een leeg filter gaat backspace naar de parent directory.
- R17. Pijl omlaag zet de focus in de lijst op het eerste getoonde item; pijl omhoog vanaf het bovenste item zet de focus terug op het filter.
- R18. Met de focus in de lijst springt typen naar het eerste item dat met de getypte tekst begint, verplaatsen de pijltjes de selectie en opent Enter het geselecteerde item.
- R19. Escape maakt het filter leeg.
- R20. Cmd+[ gaat terug naar de vorige getoonde map en Cmd+] weer vooruit; elk window houdt zijn eigen geschiedenis bij.
- R21. Een pakket zoals een `.app` gedraagt zich als file: Enter opent het, en `/` slaat het over. Het rechtermuis-menu biedt Show Package Contents om er toch in te navigeren.
- R22. Een symlink naar een directory gedraagt zich bij Enter en `/` als die directory. Een symlink waarvan het doel niet bestaat is als kapot herkenbaar en geeft bij openen een melding.

**Preview en Quick Look**

- R23. De preview pane toont van het geselecteerde item, of tijdens het filteren van het bovenste item, dezelfde voorvertoning en kerngegevens als de preview in Finder.
- R24. Met de focus in de lijst opent spatie Quick Look van het geselecteerde item. Met de focus op het filter is spatie een gewoon teken in het filter.
- R25. De breedte van de preview pane is te verslepen.

**Favorieten**

- R26. De favorietenbalk toont zelfgekozen mappen naast elkaar; een klik gaat naar die map.
- R27. Een map wordt favoriet via het rechtermuis-menu of door hem naar de balk te slepen, en verdwijnt via rechtermuis op de favoriet. Favorieten blijven bewaard tussen sessies en gelden voor alle windows.

**Rechtermuis-menu**

- R28. Rechtermuis op een directory biedt: New folder, New file, Rename, Get info, Get directory size, Chmod, Create symlink, Copy path, Open in Terminal, Duplicate, Compress, Add to favorites en Move to Trash.
- R29. Rechtermuis op het lege vlak van de lijst biedt dezelfde acties als R28 voor de getoonde map, zonder Rename, Duplicate, Compress en Move to Trash.
- R30. Rechtermuis op een file biedt: Open in Preview, Open with, Rename, Get info, Chmod, Create symlink, Copy path, Duplicate, Compress en Move to Trash.
- R31. Move to Trash vraagt bij een directory om bevestiging en bij een file niet. Cmd+Backspace doet hetzelfde voor de selectie.
- R32. Chmod opent een invoerveld dat symbolische en octale notatie accepteert, zoals `+x`, `u+x` of `644`; een ongeldige invoer geeft een melding en verandert niets.
- R33. Create symlink opent een padveld, voorgevuld met de map en naam van het aangeklikte item; na bevestigen staat op dat pad een symlink naar het aangeklikte item.
- R34. Get directory size toont de totale grootte van de directory inclusief alles eronder, en laat zien dat de berekening loopt zolang die bezig is.
- R35. Rename zet het item in rename-modus, ook via F2; Enter bevestigt en Escape annuleert.
- R36. Copy path zet het volledige pad van het item op het klembord, ook via Cmd+Option+C.
- R37. Open in Terminal opent een WezTerm-venster in die directory.
- R38. Duplicate maakt een kopie naast het origineel, ook via Cmd+D, en Compress maakt een zip-bestand naast het origineel; de naamgeving volgt Finder.

**Kopiëren, verplaatsen en slepen**

- R39. Cmd+C kopieert de geselecteerde items en Cmd+V plakt ze in de getoonde map; Cmd+Option+V verplaatst ze in plaats van te kopiëren. Dit werkt ook van en naar Finder.
- R40. Items zijn te slepen naar een directory in de lijst, naar een onderdeel van de padbalk, naar een favoriet en naar een ander window van de app.
- R41. Items zijn naar andere apps te slepen, en files uit andere apps zijn in de lijst of op een directory te laten vallen.
- R42. Slepen verplaatst binnen hetzelfde volume en kopieert naar een ander volume; Option ingedrukt kopieert altijd.
- R43. Bestaat op de bestemming al een item met dezelfde naam, dan vraagt de app of het vervangen, overgeslagen of onder een andere naam bewaard wordt.
- R44. Een kopie of verplaatsing die merkbaar lang duurt toont voortgang en is te annuleren; de app blijft intussen bruikbaar.
- R45. In de lijst zijn meerdere items te selecteren met Shift en Cmd, voor kopiëren, slepen en Move to Trash.

**Windows en starten**

- R46. Cmd+N opent een nieuw window in de home directory; windows navigeren onafhankelijk van elkaar.
- R47. De app onthoudt grootte en positie van het window en de breedte van de preview pane tussen sessies.
- R48. Een instelbare systeembrede sneltoets haalt de app naar voren, ook als een andere app actief is.
- R49. `open -a` met een directory als argument opent een window op die directory.
- R50. Rechtermuis op een aangekoppeld volume in `/Volumes` biedt Eject.

### Key Flows

- F1. Naar een map typen
  - **Trigger:** het window toont de home directory, het filter is leeg.
  - **Stappen:** HP typt `p`, de lijst toont `Pictures/`, `proj/` en `Public/`. HP typt `r`, alleen `proj/` blijft over. HP typt `/`, de app toont `proj` met een leeg filter. HP typt de eerste letters van de volgende map en herhaalt dit.
  - **Covers R10, R14.**
- F2. Een file verplaatsen naar een ander window
  - **Trigger:** HP heeft de bronmap open.
  - **Stappen:** Cmd+N, in het nieuwe window naar de doelmap typen, het item uit het eerste window naar het tweede slepen. Staat de doelmap op hetzelfde volume, dan is het item verplaatst.
  - **Covers R40, R42, R46.**
- F3. Een file verplaatsen met het toetsenbord
  - **Trigger:** het item is geselecteerd in de bronmap.
  - **Stappen:** Cmd+C, naar de doelmap typen, Cmd+Option+V. Het item staat in de doelmap en is uit de bronmap verdwenen. Cmd+[ brengt HP terug naar de bronmap.
  - **Covers R20, R39.**

### Acceptance Examples

- AE1. **Covers R10.** In de home directory met `Pictures/`, `proj/`, `Public/`, `Desktop/` en `Applications/`: na `p` staan er precies `Pictures/`, `proj/` en `Public/`; na `pr` alleen `proj/`.
- AE2. **Covers R10.** In een map met `2026-11-24-filebrowser-requirements.md` en `2026-11-20-notes.md`: na `req` begint geen naam met die tekst en toont de lijst alleen `2026-11-24-filebrowser-requirements.md`.
- AE3. **Covers R8.** In de home directory met `.zshrc` en `.claude/`: bij een leeg filter is geen van beide zichtbaar; na `.` staan beide in de lijst; na `.z` alleen `.zshrc`.
- AE4. **Covers R16.** Filter `pr` in de home directory: backspace maakt er `p` van, nog een backspace een leeg filter, de derde backspace toont `/Users`.
- AE5. **Covers R14.** Filter `p` toont `Pictures/`, `proj/`, `Public/` en `plan.md`: `/` opent `Pictures`. Filter `pl` toont alleen `plan.md`: `/` doet niets.
- AE6. **Covers R10, R18.** Focus in de lijst van een map met `alpha.txt` en `beta.txt`: `b` selecteert `beta.txt` en `alpha.txt` blijft zichtbaar.
- AE7. **Covers R31.** Move to Trash op `notes.md` verplaatst het direct naar de prullenbak; op `proj/` verschijnt eerst een bevestiging.
- AE8. **Covers R33.** Create symlink op `/Users/hp/proj/tool` met ingevuld pad `/Users/hp/bin/tool`: daarna bestaat `/Users/hp/bin/tool` als symlink naar `/Users/hp/proj/tool`.
- AE9. **Covers R7.** Een file van 1.234.567 bytes, gewijzigd op 3 maart 2026 om 9:05, toont `03-03-2026 09:05` en `1.206`.
- AE10. **Covers R9.** In `Downloads` een klik op de kolomkop van de datum en nog een klik zet het nieuwste item bovenaan; na weggaan en terugkomen staat `Downloads` nog zo gesorteerd, en de home directory nog alfabetisch.
- AE11. **Covers R21.** In `/Applications` met filter `saf`: Enter start Safari en `/` doet niets.
- AE12. **Covers R4.** In het bewerkbare pad maakt Tab van `~/pr` het pad `~/proj/` als `proj` de enige passende naam is, en van `~/P` het pad `~/P` als `Pictures` en `Public` beide passen.
- AE13. **Covers R24.** Focus in de lijst op `foto.jpg`: spatie opent Quick Look. Focus op het filter met `mijn`: spatie maakt het filter `mijn `.

### Scope Boundaries

Niet in de eerste versie:

- Zijbalk, tags, iCloud-status en netwerkschijven als aparte ingang. Externe schijven zijn bereikbaar via `/Volumes`.
- Tabs binnen een window.
- Andere weergaven dan de lijst (iconen, kolommen, galerij).
- Undo van file-operaties met Cmd+Z. Verwijderde items staan in de prullenbak.
- Finder vervangen als systeemstandaard voor "Toon in Finder" vanuit andere apps, en de open- en bewaarvensters van macOS.
- Zoeken in onderliggende mappen of via Spotlight.

### Dependencies / Assumptions

- De app draait alleen op de Mac van HP: macOS 27, gebouwd met Xcode 27.2 en Swift 6.4. Distributie via de App Store is geen doel.
- Aannames die niet apart zijn nagevraagd: de volgorde van de menu-items in R28 tot en met R30, het gedrag bij naamconflicten in R43 en het verplaatsen-of-kopiëren bij slepen in R42 volgen Finder.
- Grootte in KB rekent met 1 KB = 1.024 bytes, afgerond op hele KB, zoals `ls -lk`.
- Directories blijven bij elke sortering boven de files staan, ook bij sorteren op datum.
- WezTerm is geïnstalleerd op de Mac van HP.

### Outstanding Questions

**Deferred to Planning**

- Kan de app buiten de sandbox draaien, zodat hij zonder toestemmingsvragen in het hele bestandssysteem kan lezen en schrijven?
- Welke gegevens toont de preview pane precies onder de voorvertoning, en hoe ver komt de standaard Quick Look-component van macOS daarin?
- Verschijnt het filter als zichtbare tekst in het window, en waar?
- Welke toetscombinatie is de standaard voor de systeembrede sneltoets uit R48, zonder te botsen met bestaande sneltoetsen op de Mac van HP?
