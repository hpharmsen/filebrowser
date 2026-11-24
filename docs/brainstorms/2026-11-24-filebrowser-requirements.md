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

- **Typen filtert, de lijst springt.** Staat de focus op het filter, dan versmalt typen de lijst. Staat de focus in de lijst, dan springt de selectie naar het eerste passende item en blijft de lijst compleet. (session-settled: user-directed, gekozen boven "altijd filteren": zo werkt de lijst zoals Finder.) Governs R9, R15.
- **Verborgen files verschijnen pas bij een punt.** Geen aparte toggle. (session-settled: user-directed, gekozen boven een toggle met Cmd+Shift+.) Governs R8.
- **Favorieten in een balk boven de lijst, geen zijbalk.** (session-settled: user-directed, gekozen boven een zijbalk.) Governs R19, R20.
- **Kopiëren, plakken, slepen en meerdere windows horen bij de eerste versie.** (session-settled: user-directed.) Governs R27 tot en met R31.
- **Create symlink vraagt waar de link komt.** Het aangeklikte item is het doel. (session-settled: user-directed.) Governs R25.

### Requirements

**Venster en indeling**

- R1. Een window bestaat van boven naar beneden uit de padbalk, de favorietenbalk en daaronder de lijst met rechts ernaast de preview pane.
- R2. De padbalk toont het volledige pad van de getoonde map; elk onderdeel is klikbaar en springt naar die map.
- R3. Het hele pad is als tekst te bewerken; Enter gaat naar het ingevulde pad, en een pad dat niet bestaat geeft een melding en laat de huidige map staan.
- R4. De app volgt het uiterlijk van de moderne Finder, inclusief Liquid Glass en licht/donker volgens de systeeminstelling.
- R5. Een nieuw window opent in de home directory.

**Lijst**

- R6. De lijst toont eerst de directories en daaronder de files, elk alfabetisch en zonder onderscheid tussen hoofd- en kleine letters.
- R7. Per item staan er de naam met extensie, de wijzigingsdatum als `dd-mm-yyyy HH:MM` en de grootte in KB met een punt als duizendtalscheiding. Een directory krijgt `/` achter de naam, een symlink `@`, en een directory toont geen grootte.
- R8. Items waarvan de naam met een punt begint zijn verborgen, tenzij het filter met een punt begint.
- R9. Typen zonder focus in de lijst vult het filter aan: alleen items waarvan de naam met de getypte tekst begint blijven staan, ongeacht hoofd- of kleine letters.
- R10. De lijst werkt zichzelf bij als de inhoud van de map buiten de app verandert.

**Navigeren met het toetsenbord**

- R11. `/` opent de bovenste directory uit de gefilterde lijst en maakt het filter leeg, zodat doortypen in die map filtert.
- R12. Enter opent het bovenste item uit de gefilterde lijst: een directory wordt de getoonde map, een file opent in zijn standaardprogramma.
- R13. Backspace haalt het laatste teken van het filter weg; bij een leeg filter gaat backspace naar de parent directory.
- R14. Pijl omlaag zet de focus in de lijst op het eerste getoonde item; pijl omhoog vanaf het bovenste item zet de focus terug op het filter.
- R15. Met de focus in de lijst springt typen naar het eerste item dat met de getypte tekst begint, verplaatsen de pijltjes de selectie en opent Enter het geselecteerde item.
- R16. F2 zet het geselecteerde item in rename-modus; Enter bevestigt en Escape annuleert.
- R17. Escape maakt het filter leeg.

**Preview pane**

- R18. De preview pane toont van het geselecteerde item, of tijdens het filteren van het bovenste item, dezelfde voorvertoning en kerngegevens als de preview in Finder.

**Favorieten**

- R19. De favorietenbalk toont zelfgekozen mappen naast elkaar; een klik gaat naar die map.
- R20. Een map wordt favoriet via het rechtermuis-menu of door hem naar de balk te slepen, en verdwijnt via rechtermuis op de favoriet. Favorieten blijven bewaard tussen sessies en gelden voor alle windows.

**Rechtermuis-menu**

- R21. Rechtermuis op een directory of op het lege vlak van de lijst biedt: New folder, New file, Get directory size, Create symlink, Add to favorites en Move to Trash. Op het lege vlak gelden de acties voor de getoonde map, en ontbreekt Move to Trash.
- R22. Rechtermuis op een file biedt: Open in Preview, Open with, Get info, Chmod, Create symlink en Move to Trash.
- R23. Move to Trash vraagt bij een directory om bevestiging en bij een file niet.
- R24. Chmod opent een invoerveld dat symbolische en octale notatie accepteert, zoals `+x`, `u+x` of `644`; een ongeldige invoer geeft een melding en verandert niets.
- R25. Create symlink opent een padveld, voorgevuld met de map en naam van het aangeklikte item; na bevestigen staat op dat pad een symlink naar het aangeklikte item.
- R26. Get directory size toont de totale grootte van de directory inclusief alles eronder, en laat zien dat de berekening loopt zolang die bezig is.

**Kopiëren, slepen en windows**

- R27. Cmd+C kopieert de geselecteerde items en Cmd+V plakt ze in de getoonde map; dit werkt ook van en naar Finder.
- R28. Items zijn te slepen naar een directory in de lijst, naar een onderdeel van de padbalk, naar een favoriet en naar een ander window van de app.
- R29. Slepen verplaatst binnen hetzelfde volume en kopieert naar een ander volume; Option ingedrukt kopieert altijd.
- R30. Bestaat op de bestemming al een item met dezelfde naam, dan vraagt de app of het vervangen, overgeslagen of onder een andere naam bewaard wordt.
- R31. Cmd+N opent een nieuw window; windows navigeren onafhankelijk van elkaar.
- R32. In de lijst zijn meerdere items te selecteren met Shift en Cmd, voor kopiëren, slepen en Move to Trash.

### Key Flows

- F1. Naar een map typen
  - **Trigger:** het window toont de home directory, het filter is leeg.
  - **Stappen:** HP typt `p`, de lijst toont `Pictures/`, `proj/` en `Public/`. HP typt `r`, alleen `proj/` blijft over. HP typt `/`, de app toont `proj` met een leeg filter. HP typt de eerste letters van de volgende map en herhaalt dit.
  - **Covers R9, R11.**
- F2. Een file verplaatsen naar een ander window
  - **Trigger:** HP heeft de bronmap open.
  - **Stappen:** Cmd+N, in het nieuwe window naar de doelmap typen, het item uit het eerste window naar het tweede slepen. Staat de doelmap op hetzelfde volume, dan is het item verplaatst.
  - **Covers R28, R29, R31.**

### Acceptance Examples

- AE1. **Covers R9.** In de home directory met `Pictures/`, `proj/`, `Public/` en `Documents/`: na `p` staan er precies `Pictures/`, `proj/` en `Public/`; na `pr` alleen `proj/`.
- AE2. **Covers R8.** In de home directory met `.zshrc` en `.claude/`: bij een leeg filter is geen van beide zichtbaar; na `.` staan beide in de lijst; na `.z` alleen `.zshrc`.
- AE3. **Covers R13.** Filter `pr` in de home directory: backspace maakt er `p` van, nog een backspace een leeg filter, de derde backspace toont `/Users`.
- AE4. **Covers R11.** Filter `p` toont `Pictures/`, `proj/`, `Public/` en `plan.md`: `/` opent `Pictures`. Filter `pl` toont alleen `plan.md`: `/` doet niets.
- AE5. **Covers R9, R15.** Focus in de lijst van een map met `alpha.txt` en `beta.txt`: `b` selecteert `beta.txt` en `alpha.txt` blijft zichtbaar.
- AE6. **Covers R23.** Move to Trash op `notes.md` verplaatst het direct naar de prullenbak; op `proj/` verschijnt eerst een bevestiging.
- AE7. **Covers R25.** Create symlink op `/Users/hp/proj/tool` met ingevuld pad `/Users/hp/bin/tool`: daarna bestaat `/Users/hp/bin/tool` als symlink naar `/Users/hp/proj/tool`.
- AE8. **Covers R7.** Een file van 1.234.567 bytes, gewijzigd op 3 maart 2026 om 9:05, toont `03-03-2026 09:05` en `1.206`.

### Scope Boundaries

Niet in de eerste versie:

- Zijbalk, tags, iCloud-status en netwerkschijven als aparte ingang. Externe schijven zijn bereikbaar via `/Volumes`.
- Tabs binnen een window.
- Andere weergaven dan de lijst (iconen, kolommen, galerij) en sorteren op een andere kolom dan naam.
- Undo van file-operaties met Cmd+Z. Verwijderde items staan in de prullenbak.
- Finder vervangen als systeemstandaard voor "Toon in Finder" vanuit andere apps.
- Zoeken in onderliggende mappen of via Spotlight.

### Dependencies / Assumptions

- De app draait alleen op de Mac van HP: macOS 27, gebouwd met Xcode 27.2 en Swift 6.4. Distributie via de App Store is geen doel.
- Aannames die niet apart zijn nagevraagd: de volgorde van de menu-items in R21 en R22, het gedrag bij naamconflicten in R30 en het verplaatsen-of-kopiëren bij slepen in R29 volgen Finder.
- Grootte in KB rekent met 1 KB = 1.024 bytes, afgerond op hele KB, zoals `ls -lk`.

### Outstanding Questions

**Deferred to Planning**

- Kan de app buiten de sandbox draaien, zodat hij zonder toestemmingsvragen in het hele bestandssysteem kan lezen en schrijven?
- Welke gegevens toont de preview pane precies onder de voorvertoning, en hoe ver komt de standaard Quick Look-component van macOS daarin?
- Verschijnt het filter als zichtbare tekst in het window, en waar?
