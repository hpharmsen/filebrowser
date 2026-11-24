---
title: Filebrowser - Plan
type: feat
date: 2026-11-24
topic: filebrowser
artifact_contract: ce-unified-plan/v1
product_contract_source: legacy-requirements
origin: docs/brainstorms/2026-11-24-filebrowser-requirements.md
execution: code
---

# Filebrowser - Plan

## Goal Capsule

- **Objective:** HP komt met een paar toetsaanslagen in de juiste map en doet daar de gangbare file-operaties, zonder Finder te openen.
- **Means:** Een native macOS-app in Swift met een AppKit-venster rond een `NSTableView`, bovenop een los testbare kernbibliotheek (KTD1, KTD2).
- **Authority:** Bij productgedrag wint de Product Contract (R-IDs), daarna de Assumptions (AS-IDs). Bij techniek winnen de KTD's. Een unit overschrijft geen van beide.
- **Execution profile:** Greenfield. Kernlogica test-first met Swift Testing, UI-units met een smoke-run van de gebouwde app.
- **Stop conditions:** Stop en meld het als een session-settled Key Decision technisch niet haalbaar blijkt, als een AS-aanname in de praktijk botst met een R, als samengestelde tekens het filter niet bereiken langs de route uit KTD20, of als de sneltoets de app na een echte toetsdruk niet naar voren haalt.
- **Finishes and ships:** De uitvoerder levert alle units, U17 als laatste. HP installeert zelf via `./publish.sh` en geeft eenmalig Full Disk Access.

---

## Product Contract

Bron: `docs/brainstorms/2026-11-24-filebrowser-requirements.md`, met dezelfde R-, F- en AE-nummers. R51 komt van HP.

### Summary

Een native macOS-app die Finder vervangt voor dagelijks navigeren. Typen filtert de getoonde map, `/` duikt de bovenste map in, en de gangbare file-operaties zitten onder rechtermuis, sneltoetsen en slepen.

### Problem Frame

Naar een map navigeren in Finder kost HP te veel klikken, en operaties als chmod, een symlink maken of een pad kopiëren zitten er niet of onhandig in. Het doel uit `docs/doel.md`: makkelijker naar de juiste directory en daar bepaalde file-operaties uitvoeren.

### Key Decisions

- **Typen filtert, de lijst springt.** (session-settled: user-directed, gekozen boven "altijd filteren": zo werkt de lijst zoals Finder.) Governs R10, R18.
- **Het filter matcht op het begin van de naam, en pas op een deel als het begin niets geeft.** (session-settled: user-approved, gekozen boven "altijd op een deel": het voorbeeld met `p` en `pr` blijft werken en namen met een datum vooraan zijn toch vindbaar.) Governs R10.
- **Verborgen files verschijnen pas bij een punt.** (session-settled: user-directed, gekozen boven een toggle met Cmd+Shift+.) Governs R8.
- **Favorieten in een balk boven de lijst, geen zijbalk.** (session-settled: user-directed, gekozen boven een zijbalk.) Governs R26, R27.
- **Kopiëren, plakken, slepen en meerdere windows horen bij de eerste versie.** (session-settled: user-directed.) Governs R39, R40, R41, R42, R43, R44, R45, R46, R47.
- **Create symlink vraagt waar de link komt.** (session-settled: user-directed.) Governs R33.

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
- R51. Het shell-commando `fb` opent een window op de huidige directory van die shell; `fb <pad>` opent een window op dat pad.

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

#### Deferred to Follow-Up Work

- Bestanden ontvangen die een andere app als file promise aanbiedt (Mail-bijlagen, afbeeldingen uit een browser). Trigger: een sleep uit zo'n app naar de lijst doet niets.
- Type-specifieke gegevens in de preview pane, zoals afmetingen van een afbeelding of duur van een video. Trigger: HP mist ze bij dagelijks gebruik.
- Handmatig verversen voor volumes die geen FSEvents geven. Trigger: een netwerkvolume toont verouderde inhoud.

### Dependencies / Assumptions

- De app draait alleen op de Mac van HP: macOS 27, gebouwd met Xcode 27.2 en Swift 6.4. Distributie via de App Store is geen doel.
- De volgorde van de menu-items in R28 tot en met R30, het gedrag bij naamconflicten in R43 en het verplaatsen-of-kopiëren bij slepen in R42 volgen Finder.
- Grootte in KB rekent met 1 KB = 1.024 bytes op de logische bestandsgrootte.
- Directories blijven bij elke sortering boven de files staan, ook bij sorteren op datum.
- WezTerm staat in `/Applications/WezTerm.app`.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **AppKit-schil, geen SwiftUI-`Table`.** `NSApplicationDelegate`, één `NSWindowController` per window, `NSToolbar`, `NSSplitView` en een `NSTableView` met vaste rijhoogte. SwiftUI mag alleen in bladviews zonder toetsenbordlogica, via `NSHostingView`. Reden: R14 tot en met R19, R24, R35 en R40 vragen controle over first responder, type-select, inline rename en drop-validatie per rij, en `Table` heeft daar geen API voor. Forumrapporten melden bovendien haperingen van `Table` bij veel rijen. Liquid Glass (R5) komt mee met de standaard toolbar en split view op de macOS 26+ SDK.
- KTD2. **Swift package met twee targets.** `FilebrowserCore` bevat alle logica en importeert geen AppKit en geen `NSWorkspace`; Foundation en systeemframeworks zonder UI, zoals CoreServices voor FSEvents, mogen wel. `Filebrowser` is de AppKit-executable. `scripts/build_app.sh` zet de `.app`-bundel in elkaar met `Resources/Info.plist` en het icoon (KTD18). Reden: SwiftPM kent geen app-product, een `.xcodeproj` is voor agents lastig te onderhouden, en XcodeGen en Tuist zijn niet geïnstalleerd.
- KTD3. **Het filter is een buffer in het model, geen tekstveld.** De tabel blijft first responder. "Focus op het filter" en "focus in de lijst" uit R10 en R18 zijn een toestand van `BrowserState`, niet van AppKit. Reden: een echt tekstveld kaapt Cmd+C, Cmd+V en Cmd+Backspace met tekstgedrag.
- KTD4. **`BrowserState` is de enige eigenaar van het Keyboard contract en van de toestand van een window.** Een pure toestandsmachine in de kern met twee ingangen: toetsen en commando's (KTD20). Ze geeft de nieuwe toestand en effecten terug.
  - *Eigendom.* `BrowserState` bezit filter, focustoestand, selectie (als item-URL's, niet als rij-indexen), de zichtbare rijen en de sortering. De tabel is weergave: één renderroutine in `BrowserWindowController` schrijft de toestand naar de tabel en dempt intussen de delegate-callbacks, zodat een programmatische selectie niet terugkaatst. Een klik komt binnen als invoer "gebruiker selecteerde deze URL's", een klik op een kolomkop als invoer "sorteer op". AppKit bezit alleen scrollpositie, het ankerpunt van Shift-selectie, kolombreedtes en de first responder.
  - *Type-select.* `BrowserState` houdt de buffer bij met een injecteerbare klok; de type-select van AppKit staat uit.
  - *Laden.* Navigeren zet de toestand op Laden. Tekst, `/`, Enter, Backspace, Escape en pijlen komen in een wachtrij van hooguit 64 toetsen en worden in volgorde afgespeeld zodra de items binnen zijn. Elke lijstvraag heeft een volgnummer; een antwoord met een ouder nummer wordt genegeerd. Tijdens Laden zijn er geen commandodoelen en geen previewdoel. Een mislukte lijsting is een eigen invoer: "geen rechten" maakt de navigatie af met de melding uit R12, "bestaat niet" blijft in de oude map; in beide gevallen vervalt de wachtrij. De geschiedenis krijgt pas een item als de navigatie slaagt.
  - Reden: zo zijn AE1 tot en met AE6, AE11 en AE13 zonder UI te testen, en klopt doortypen op typsnelheid.
- KTD5. **Swift 6-taalmodus.** De app-target krijgt MainActor als standaardisolatie. De kern is `nonisolated`, geeft `Sendable` waardetypes terug en doet alle I/O (lijsten, sorteren, grootte berekenen, kopiëren) buiten de main actor. `SettingsStore` is de uitzondering: die is aan de main actor gebonden, zodat zijn notificaties synchroon op de main thread aankomen.
- KTD6. **Niet gesandboxed, gesigneerd met de vaste Apple Development-identiteit uit de keychain.** Bundle-ID `nl.harmsen.filebrowser`. Reden: TCC koppelt toestemmingen aan bundle-ID plus designated requirement. Met deze identiteit bestaat die uit de identifier en de naam van het certificaat, zonder `cdhash`, en blijft dus gelijk over builds heen; ad-hoc signing geeft een kale `cdhash` en maakt van elke build een nieuwe app. Zonder sandbox blijven er wel TCC-vragen voor Desktop, Documents, Downloads en externe volumes. HP geeft daarom eenmalig Full Disk Access. Installeren vervangt de bundel in zijn geheel en voegt nooit samen met de oude, omdat achtergebleven bestanden de handtekening breken.
- KTD7. **Meekijken met FSEvents.** Eén stream per window op de getoonde map. Bij een event de map opnieuw lijsten; events zelf worden niet geïnterpreteerd. Per window loopt hooguit één lijsting tegelijk: komen er events binnen terwijl er een loopt, dan volgt er precies één na afloop, en tussen de start van twee herlijstingen zit minstens 0,5 seconde. De watcher start vóór de eerste lijsting en stopt bij navigeren en bij het sluiten van het window. Een herlijsting door FSEvents zet de toestand niet op Laden en raakt scrollpositie, selectie en filter niet (AS12). Reden: een `DispatchSource` op een file descriptor houdt het volume vast en blokkeert Eject (R50), en mist wijzigingen in grootte en datum. Zonder de 0,5 seconde kost een build in de getoonde map bij 10.000 items een volle processorkern.
- KTD8. **Kopiëren met `copyfile(3)`, altijd via een tijdelijke naam.**
  - *Schrijven.* `copyfile` draait met clone-vlag, recursief, zonder symlinks te volgen, en schrijft nooit naar de eindnaam. Elke kopie landt op een herkenbare tijdelijke naam in de doelmap en komt met een exclusieve rename op zijn plek. Bestaat de eindnaam dan toch, dan volgt de conflictvraag opnieuw. Reden: gemeten op deze machine overschrijft `copyfile` zonder clone-vlag stil een naam die alleen in hoofdletters verschilt, en nest het een map in een bestaande map met dezelfde naam.
  - *Replace.* Eerst volledig kopiëren naar de tijdelijke naam, dan het verdrongen origineel naar de prullenbak, dan de exclusieve rename. Een crash laat het origineel op zijn plek of in de prullenbak. Op een volume zonder prullenbak gebeurt het met een atomaire wissel en verdwijnt het origineel pas daarna; de conflictvraag zegt dan dat het definitief is.
  - *Verplaatsen.* Binnen een volume een exclusieve rename. Tussen volumes kopiëren en daarna de bron verwijderen, alleen als voor dat item alles klopt: geen fout vastgelegd en niet geannuleerd, evenveel items gekopieerd als vooraf geteld, grootte en wijzigingsdatum van elk bronbestand onveranderd, en de eindrename gelukt. De bron wordt per gekopieerd item verwijderd en mappen niet-recursief, zodat een file dat er tijdens de kopie bij kwam blijft staan. Bij een deelfout blijft de bron compleet en verdwijnt de tijdelijke bestemming.
  - *Voortgang en fouten.* Een gekloond file geeft geen voortgang in bytes: de motor telt vooraf het totaal en hoogt de voortgang per afgerond file op, en gebruikt de byte-callbacks alleen bij een echte kopie. Fouten worden in de callback vastgelegd, want `copyfile` geeft ook na een overgeslagen fout 0 terug. Annuleren wordt in elke callback gecontroleerd.
  - *Opruimen.* De motor verwijdert alleen tijdelijke namen die deze operatie zelf maakte, nooit een eindnaam. Tijdelijke items die na een crash achterblijven worden niet automatisch verwijderd.
  - Duplicate (R38) loopt via dezelfde motor. Reden voor `copyfile` boven `FileManager.copyItem`: die geeft geen voortgang en is niet netjes af te breken (R44).
- KTD9. **Operaties horen bij de app, niet bij een window.** `AppDelegate` bezit één `OperationCenter` met een eigen voortgangspaneel. Conflictvragen verschijnen op dat paneel. Het paneel verschijnt na 1 seconde, of eerder zodra er een conflictvraag of fout te tonen is. `OperationCenter` houdt nooit een window vast; windows zien het resultaat via hun watcher. Reden: een window kan wegnavigeren of sluiten terwijl de kopie loopt.
- KTD10. **Klembord en slepen via file-URL's op `NSPasteboard`.** Het klembord kent geen "knippen": de plakkende kant beslist. Cmd+Option+V is dus een eigen actie die verplaatst wat er op het klembord staat. Zo werkt R39 in beide richtingen met Finder. Een tweede Cmd+Option+V met hetzelfde klembord geeft per item de fout "bron is weg" en verder niets.
- KTD11. **Preview pane is één hergebruikte `QLPreviewView` plus een eigen gegevensblok.** `QLPreviewView` toont alleen de voorvertoning. Het blok eronder toont naam, soort, grootte, aangemaakt, gewijzigd en laatst geopend, uit de waarden die bij het lijsten al zijn opgehaald, zonder extra I/O op de main actor. Selectiewissels hebben een debounce van 100 ms die bij elke wissel opnieuw begint. Quick Look op spatie loopt via `QLPreviewPanel`. Get info hergebruikt hetzelfde gegevensblok in een los paneel, aangevuld met eigenaar, rechten, volledig pad en het doel van een symlink.
- KTD12. **Systeembrede sneltoets met Carbon `RegisterEventHotKey`.** Geen extra dependency en geen Accessibility-toestemming. De functie staat zonder deprecation in de macOS 27 SDK en registreren gaf in een proef geen toestemmingsvraag. De handler is een C-callback zonder context die een vaste MainActor-callback aanroept; dat compileert in Swift 6-modus. Naar voren halen gebeurt door de eigen bundel te heropenen via `NSWorkspace`. Reden: in een proef vanuit een achtergrond-app lukte dat wel, en `NSApp.activate()`, `activate(ignoringOtherApps:)` en `NSRunningApplication.activate(options:)` niet. Van die drie is alleen `activate(ignoringOtherApps:)` in de headers als uitgefaseerd gemarkeerd; bij `NSRunningApplication.activate(options:)` geldt dat alleen voor de optie `ignoringOtherApps`. Standaard Ctrl+Option+Cmd+F, in te stellen in een instellingenvenster met een eigen opnameveld.
- KTD13. **`open -a` zonder documenttype-declaratie.** `open -a` geeft een map door aan `application(_:open:)`, ook zonder `CFBundleDocumentTypes`; dat is met twee proefbundels bevestigd, warm en bij koude start. De declaratie blijft dus weg, zodat de app niet in "Open met" voor mappen verschijnt en nooit standaard-handler kan worden. Bij een koude start komt `application(_:open:)` vóór `applicationDidFinishLaunching`: de app opent het home-window alleen als er dan nog geen URL is binnengekomen.
- KTD14. **Instellingen in `UserDefaults` achter één `SettingsStore`.** Favorieten, sortering per map en de sneltoets. Windows luisteren naar wijzigingen, zodat een favoriet direct in alle windows klopt. De sortering leest een window bij het navigeren. Windowframe en breedte van de preview pane gebruiken de autosave van `NSWindow` en `NSSplitView`.
- KTD15. **Eén keer sorteren en één keer normaliseren per lijsting.** Sorteren op naam gebruikt `localizedStandardCompare`: hoofdletterongevoelig (R6) en `file2` voor `file10`, zoals Finder. Het sorteren gebeurt op de achtergrondtaak van de lijsting, nooit per toets; het filter behoudt de volgorde. Elk `FileItem` draagt een vooraf berekende zoeknaam, hoofdletter- en diakriet-ongevoelig en canoniek genormaliseerd omdat macOS namen in NFD opslaat. Filter en type-select vergelijken alleen op die zoeknaam. De zichtbare rijen zijn indexen in de volledige lijst, geen kopie. Reden: gemeten kost sorteren 93 ms bij 10.000 items en 1,2 seconde bij 100.000, meer dan het lijsten zelf; filteren op de zoeknaam kost 0,3 ms bij 10.000 items tegen 3 ms met normaliseren per toets.
- KTD16. **Logging met `os.Logger`.** Fouten die de gebruiker raken verschijnen als melding in het window of op het operatiepaneel. Er is geen server, dus geen externe foutrapportage.
- KTD17. **Twee plekken voor meldingen in een window.** Tekst in plaats van de lijst alleen als er geen rijen te tonen zijn: een lege map, een filter zonder resultaat (R11) of ontbrekende rechten (R12). Alle andere meldingen komen op één statusregel direct onder de padbalk, die na 5 seconden of bij de volgende toets verdwijnt en nooit de first responder krijgt. Fouten bij invoer (rename, chmod, symlinkpad, naam) blijven in het eigen veld staan.
- KTD18. **App-icoon in het `.icon`-formaat, met `assets/icon.icns` als terugval.** `assets/AppIcon.icon` is een map met `icon.json` en een submap `Assets`. Het bestand is met de hand te maken: de achtergrond staat als `fill` in `icon.json` en de voorgrond is één laag met een SVG zonder achtergrondvlak. `actool` compileert de map tot `Assets.car`; een proef op deze machine gaf exit 0 en renditions voor licht, donker en getint. De `Info.plist` krijgt `CFBundleIconName` en `CFBundleIconFile`. De bundel houdt de handgemaakte `assets/icon.icns`, niet de uitgeklede `.icns` die `actool` erbij schrijft. Een kapotte `icon.json` geeft exit 1; het buildscript bouwt dan door met alleen de `.icns`.
- KTD19. **`fb` is een shellscript van een paar regels.** Het roept `open -b nl.harmsen.filebrowser` aan met het opgegeven pad of anders de huidige directory. Reden voor het bundle-ID in plaats van de naam: een tweede `Filebrowser.app`, zoals die in `.build`, kan dan niet per ongeluk starten. Een pad dat niet bestaat meldt `open` zelf, met exit 1 en zonder de app te starten. `publish.sh` zet het script in `~/.local/bin`, dat op het PATH staat.
- KTD20. **Eén toetsroute en één commandoroute.**
  - *Toetsen.* Elke `keyDown` zonder Cmd gaat naar de tekstinvoer van AppKit en nergens anders heen. Tekst komt terug als ingevoerd teken, ook spatie en `/`, en samengestelde tekens zoals `é` als één teken; de tabel implementeert daarvoor het tekstinvoerprotocol van AppKit met de tussenstand in de view. Pijl omhoog en omlaag, Enter, Backspace, Escape en Tab komen terug als opdracht en worden toetsen uit het Keyboard contract. Andere opdrachten, zoals Page Down of Shift-pijl, gaan in de toestand Lijst naar de tabel zelf en komen terug als selectie-invoer; in de toestand Filter doen ze niets, zonder piep.
  - *Herhaling.* Een toets draagt een herhaalvlag. Een herhaalde toets navigeert niet (AS28).
  - *Commando's.* Cmd-combinaties bereiken `keyDown` niet; het menu vangt ze eerst. `MainMenu` gebruikt de standaardselectors voor kopiëren, plakken en alles selecteren, zodat een tekstveld in rename of padbewerking ze zelf afhandelt. De tabel stuurt ze door naar de commando-ingang van `BrowserState`. `MenuModel` is de enige bron voor aan of uit, voor het rechtermuis-menu en het hoofdmenu samen. Item-commando's zijn uitgeschakeld zolang de tabel niet de first responder is. Reden: anders gooit Cmd+Backspace tijdens rename het file weg in plaats van tekst te wissen.
- KTD21. **Prestatiebudgetten.** Gemeten in een release-build op deze machine, warm.

| Pad | 1.000 items | 10.000 items | 100.000 items |
|---|---|---|---|
| Toets tot nieuwe rijen op het scherm (p95) | 16 ms | 16 ms | 50 ms |
| Lijsten, waarden lezen en sorteren | 30 ms | 250 ms | 2,5 s |
| Navigeren tot de eerste rijen zichtbaar zijn | 100 ms | 300 ms | 3 s |
| `BrowserState`: een toets of nieuwe items verwerken | 2 ms | 2 ms | 20 ms |
| Filter toepassen op de zoeknamen | 1 ms | 2 ms | 10 ms |

  Na 150 ms in de toestand Laden toont de statusregel dat de map laadt. Rijen verschijnen in één keer, niet in delen, omdat de sortering alle namen nodig heeft. Een lijsting is af te breken en controleert dat minstens elke 1.000 items. Het model kost ongeveer 400 bytes per item inclusief zoeknaam, dus 40 MB bij 100.000 items; de grens is 60 MB.

### Assumptions

Keuzes die het requirementsdocument openlaat. HP kan ze omgooien; tot dan gelden ze als productgedrag.

- AS1. Het filter staat zichtbaar in de padbalk, als geaccentueerde tekst direct achter het laatste padonderdeel. `~/proj/` met filter `fi` leest als `~/proj/fi`. Bij `/` of Enter op een directory klapt het getypte deel uit tot de volledige mapnaam: `~/pr` wordt `~/proj/`.
- AS2. Met de focus op het filter werken F2, Cmd+C, Cmd+D, Cmd+Option+C en Cmd+Backspace op het bovenste item, maar alleen als het filter niet leeg is. Bij een leeg filter doen ze niets. Enter opent ook bij een leeg filter het bovenste item (R15).
- AS3. Backspace volgt R16 in beide focustoestanden. Escape maakt het filter leeg en zet de focus terug op het filter.
- AS4. New folder en New file op een directory-rij maken het item in die directory aan. Op het lege vlak in de getoonde map. Beide vragen de naam in een invoerveld.
- AS5. Cmd+L en een klik op het lege deel van de padbalk starten het bewerken van het pad. Escape annuleert.
- AS6. De app start met één window in de home directory. Het laatste window sluiten houdt de app actief. De sneltoets of een klik op het Dock-icoon opent dan een nieuw window. `open -a` opent altijd een nieuw window.
- AS7. Elke mapwissel maakt het filter leeg en zet de focus op het filter. Omhoog of terug gaan scrolt de map waar HP vandaan kwam in beeld, zonder hem te selecteren. Terug en vooruit herstellen het filter niet.
- AS8. Een symlink naar een directory sorteert bij de directories en toont alleen `@`. Een pakket sorteert bij de files, zonder `/` en zonder grootte. Na het openen van een symlink blijft het logische pad staan, zodat Backspace naar de map met de symlink teruggaat.
- AS9. Eerst vallen verborgen namen af, tenzij het filter met een punt begint. Daarna geldt begin-van-de-naam, en als dat niets geeft deel-van-de-naam, over dezelfde verzameling. `zsh` vindt `.zshrc` dus niet.
- AS10. Type-select in de lijst heeft een buffer die na ongeveer een seconde zonder toets leegloopt, en zoekt alleen in de zichtbare rijen.
- AS11. Grootte in KB rondt naar boven af. Een file van 1 byte toont `1`, een leeg file `0`.
- AS12. Bij verversen (R13) blijven filter en selectie staan. Is het geselecteerde item weg, dan schuift de selectie naar dezelfde rij-index. Rename-modus en open invoervelden worden niet afgebroken.
- AS13. Verdwijnt de getoonde map, dan gaat het window naar de dichtstbijzijnde bestaande ouder en toont een melding. Een favoriet of geschiedenis-item dat niet meer bestaat geeft een melding en laat de huidige map staan.
- AS14. Plakken in de bronmap maakt een `naam copy`. Verplaatsen naar de eigen map doet niets. Kopiëren of verplaatsen naar een eigen submap wordt geweigerd met een melding, en een map die de bron bevat is niet te vervangen. Of twee paden hetzelfde item zijn bepaalt de app aan volume en file-ID, niet aan de tekst van het pad.
- AS15. Bij meerdere items heeft de conflictvraag de keuzes Stop, Skip, Replace en Keep Both met "voor alle". Replace op een map vervangt de map en voegt niet samen. Het vervangen origineel gaat naar de prullenbak, zodat Replace terug te draaien is; op een volume zonder prullenbak is Replace definitief en zegt de vraag dat (KTD8). Fouten per item stoppen de rest niet; aan het eind volgt één overzicht. Annuleren laat voltooide items staan en ruimt het halve item op.
- AS16. Voortgang verschijnt als een operatie langer dan 1 seconde loopt (KTD9). Afsluiten tijdens een operatie vraagt: annuleren en afsluiten, of doorgaan. Annuleren en afsluiten wacht tot het opruimen klaar is.
- AS17. Move to Trash op een selectie met minstens één directory vraagt één keer om bevestiging. Alleen als het volume geen prullenbak heeft vraagt de app of de items definitief weg mogen, met het aantal items en de naam van het volume; bij een andere fout, zoals ontbrekende rechten, biedt hij dat niet aan. Definitief verwijderen haalt een symlink zelf weg, nooit zijn doel.
- AS18. Rename selecteert de naam zonder extensie. Een bestaande naam geeft een melding en blijft in rename-modus. Een lege naam annuleert. Een naam met `/` wordt geweigerd.
- AS19. Bij een meervoudige selectie biedt het menu Copy path (één pad per regel), Compress (één `Archive.zip` naast de items), Chmod (dezelfde invoer toegepast op elk item) en Move to Trash; de andere acties zijn uitgeschakeld. Kopiëren, plakken en slepen werken op de hele selectie (R45). Rechtermuis buiten de selectie selecteert eerst die rij.
- AS20. Chmod werkt niet recursief en volgt `chmod(1)`, inclusief de umask bij een kale `+x`.
- AS21. Create symlink maakt een absolute link, vult `~` in en overschrijft nooit. Bestaat het pad al of ontbreekt de bovenliggende map, dan volgt een melding en blijft het invoerveld open.
- AS22. Directory size volgt geen symlinks.
- AS23. Nieuwe favorieten komen achteraan. Past de balk niet, dan staat de rest achter een menu aan het eind.
- AS25. Met de focus op het filter is de bovenste rij licht gemarkeerd als doel van Enter, zichtbaar anders dan een selectie. De preview pane volgt die rij. Een klik, Shift-klik, Cmd-klik of rechtermuis op een rij maakt er een selectie van en zet de focus in de lijst; het filter blijft staan. Een klik op het lege vlak wist de selectie en zet de focus op het filter.
- AS26. Bij meerdere geselecteerde items opent Enter alle files in de selectie en slaat directories over; `/` doet dan niets.
- AS27. Kopiëren slaat FIFO's, sockets en device-bestanden over en meldt ze in het overzicht. Twee hard links naar hetzelfde file worden twee losse files. Een volle schijf of een volume dat tijdens de kopie verdwijnt is een fout voor dat item; de bron blijft intact.
- AS28. Een ingehouden toets navigeert niet: Backspace ingedrukt houden maakt het filter leeg en stopt daar, en gaat pas bij een nieuwe aanslag naar de parent. Escape tijdens het laden breekt de lijsting af en gaat terug naar de vorige map.

### High-Level Technical Design

**Componenten**

```mermaid
flowchart TB
  subgraph App["Filebrowser (AppKit)"]
    AD[AppDelegate]
    WC[BrowserWindowController]
    TV[FileTableView]
    PB[PathBarView]
    FB[FavoritesBarView]
    PV[PreviewPaneController]
    IA[ItemActions en ContextMenuBuilder]
    TA[TransferActions]
    OP[OperationPanelController]
    HK[GlobalHotkey]
  end
  subgraph Core["FilebrowserCore"]
    BS[BrowserState]
    DL[DirectoryLister]
    IF[ItemFilter en ItemSorter]
    DW[DirectoryWatcher]
    FO[FileOperations]
    CE[CopyEngine]
    SS[SettingsStore]
  end
  AD --> WC
  AD --> HK
  WC --> TV
  WC --> PB
  WC --> FB
  WC --> PV
  TV -->|toetsen| BS
  BS -->|effecten| WC
  WC --> DL
  BS --> IF
  DW -->|map gewijzigd| WC
  IA --> FO
  TA --> CE
  CE -->|voortgang, conflicten| OP
  FB --> SS
  WC --> SS
```

**Focustoestanden van een window**

```mermaid
stateDiagram-v2
  [*] --> Filter
  Filter --> Lijst: pijl omlaag
  Filter --> Lijst: klik of rechtermuis op een rij, Cmd+A
  Lijst --> Filter: klik op het lege vlak
  Filter --> Laden: mapwissel
  Lijst --> Laden: mapwissel
  Laden --> Filter: items binnen, wachtrij afgespeeld
  Laden --> Filter: Escape of mislukt, vorige map
  Lijst --> Filter: pijl omhoog vanaf rij 1
  Lijst --> Filter: Escape
  Filter --> Padbewerking: Cmd+L
  Lijst --> Padbewerking: Cmd+L
  Padbewerking --> Filter: Enter of Escape
  Filter --> Rename: F2 met niet-leeg filter
  Lijst --> Rename: F2
  Rename --> Filter: Enter of Escape, kwam uit Filter
  Rename --> Lijst: Enter of Escape, kwam uit Lijst
```

Filter, Lijst en Laden zijn toestanden van `BrowserState` (KTD4). Padbewerking en Rename zijn dat niet: het zijn echte tekstvelden die de first responder krijgen, en zolang de tabel die niet heeft bereikt geen toets `BrowserState`. Padbewerking keert altijd terug naar Filter, Rename naar de toestand van daarvoor. Een open invoerveld of bevestiging vangt alle toetsen behalve Cmd+N.

**Keyboard contract**

| Toets | Focus op filter | Focus in lijst |
|---|---|---|
| Letters, cijfers, leestekens | Achter het filter | Type-select (AS10) |
| `.` als eerste teken | Toont verborgen items (R8) | Type-select |
| `/` | Open de eerste directory die geen pakket is, anders niets | Open de selectie als die precies één directory is en geen pakket |
| Spatie | Achter het filter | Quick Look |
| Enter | Open het bovenste item; niets bij een lege lijst | Open de selectie; bij meerdere items AS26 |
| Backspace | Teken weg; bij leeg filter naar de parent; niets in `/` | Hetzelfde |
| Escape | Filter leeg | Filter leeg, focus naar filter |
| Pijl omlaag | Focus naar rij 1 | Selectie omlaag |
| Pijl omhoog | Niets | Selectie omhoog; vanaf rij 1 focus naar filter |
| Tab | Niets | Niets |
| F2, Cmd+C, Cmd+D, Cmd+Option+C, Cmd+Backspace | Bovenste item bij niet-leeg filter (AS2) | Selectie |
| Cmd+V, Cmd+Option+V | Plak of verplaats in de getoonde map | Hetzelfde |
| Cmd+A | Selecteer alle rijen, focus naar lijst | Selecteer alle rijen |
| Cmd+[ en Cmd+] | Terug en vooruit | Hetzelfde |
| Cmd+L | Start padbewerking | Hetzelfde |
| Cmd+N | Nieuw window in home | Hetzelfde |

### Output Structure

```text
Package.swift
VERSION
runlocal.sh
publish.sh
scripts/build_app.sh
scripts/fb
assets/AppIcon.icon/
Resources/Info.plist
Sources/FilebrowserCore/
  FileItem.swift
  DirectoryLister.swift
  ItemSorter.swift
  ItemFormatter.swift
  ItemFilter.swift
  PathCompleter.swift
  ChmodParser.swift
  BrowserState.swift
  NavigationHistory.swift
  FileOperations.swift
  CopyNaming.swift
  DirectorySizer.swift
  CopyEngine.swift
  TransferPlanner.swift
  DirectoryWatcher.swift
  SettingsStore.swift
  MenuModel.swift
Sources/Filebrowser/
  main.swift
  AppDelegate.swift
  MainMenu.swift
  BrowserWindowController.swift
  FileTableView.swift
  FileTableView+Keyboard.swift
  FileTableView+DragDrop.swift
  PathBarView.swift
  FavoritesBarView.swift
  PreviewPaneController.swift
  MetadataView.swift
  InfoPanelController.swift
  ContextMenuBuilder.swift
  ItemActions.swift
  InputSheets.swift
  TransferActions.swift
  OperationCenter.swift
  OperationPanelController.swift
  GlobalHotkey.swift
  SettingsWindowController.swift
Tests/FilebrowserCoreTests/
  (één testbestand per kernbestand, test_<module> wordt hier <Module>Tests.swift)
docs/architecture.md
docs/acceptance.md
```

### Risks

| Risico | Gevolg | Maatregel |
|---|---|---|
| `QLPreviewView` hapert of lekt bij snel wisselen van selectie | Preview pane flikkert of het geheugen loopt op | Debounce van 100 ms, `close()` bij afbreken, en terugvallen op `QLThumbnailGenerator` als het in U12 niet stabiel wordt |
| Liquid Glass ziet er met een eigen padbalk en favorietenbalk anders uit dan Finder | R5 voelt niet af | U10 bouwt de schil eerst kaal met standaard toolbar en split view en vergelijkt naast Finder voordat de balken inhoud krijgen |
| TCC-vragen blijven komen ondanks Full Disk Access | Mappen tonen de melding uit R12 | U1 legt bundle-ID en identiteit vast; U17 controleert na installatie Desktop, Documents, Downloads en een extern volume |
| Carbon-sneltoets met alleen Option of Option+Shift werkt niet op recente macOS-versies | De sneltoets doet niets | Het opnameveld weigert combinaties zonder Cmd of Ctrl |
| Het volgen van Finder bij "copy"-naamgeving en zip-inhoud wijkt af | R38 klopt net niet | U6 legt de namen vast tegen wat Finder op macOS 27 werkelijk maakt, en neemt dat op als testgegevens |
| De eigen bundel heropenen haalt de app na een echte toetsdruk niet naar voren; de proef gebruikte een timer | R48 werkt niet | U16 test dit als eerste scenario, vóór het instellingenvenster |
| Samengestelde tekens bereiken het filter niet zonder volledig tekstinvoerprotocol op de tabel | Namen met accenten zijn niet te filteren | U19 begint met een proef op Option+E gevolgd door `e` |
| Een uitgeschakeld menucommando valt tijdens rename niet door naar het tekstveld | Cmd+Backspace en Cmd+A doen in rename niets | U14 heeft hier een scenario voor; lukt het niet, dan handelt de naamcel die twee combinaties zelf af |
| Een klik in de preview pane geeft `QLPreviewView` de first responder | Typen bereikt het filter niet meer | U12 heeft hier een scenario voor; het window geeft de first responder terug aan de tabel |
| Kennis over macOS 27-gedrag komt deels uit headers en niet uit documentatie | Een API gedraagt zich anders dan verwacht | De genoemde API's zijn in de SDK-headers gecontroleerd; gedrag wordt per UI-unit in de draaiende app bevestigd |

### Sources & Research

- SDK-controle op deze machine: `NSGlassEffectView`, `NSTableView.allowsTypeSelect`, `QLPreviewView`, `QLPreviewPanel`, `RegisterEventHotKey` in `CarbonEvents.h`, `COPYFILE_STATE_STATUS_CB` in `copyfile.h`, en in de app-target `NSWorkspace.unmountAndEjectDevice` en `open(_:withApplicationAt:configuration:)` staan zonder deprecation in de macOS 27 SDK. `activate(ignoringOtherApps:)` is daar als uitgefaseerd gemarkeerd.
- Proeven op deze machine met `copyfile` op APFS: met clone-vlag alleen start- en eindcallbacks per file; zonder clone-vlag overschrijft het stil een naam die alleen in hoofdletters verschilt; een map kopiëren naar een bestaande map met dezelfde naam nest de bron erin; een exclusieve rename op een bestaande naam faalt en laat het doel ongemoeid; hard links worden losse files; symlinks en extended attributes blijven behouden.
- Meting op deze machine, lege files, warm: `contentsOfDirectory` met zeven resource keys kost 34 ms bij 10.000 items en 350 ms bij 100.000; waarden uitlezen 58 en 600 ms; sorteren met `localizedStandardCompare` 93 en 1.200 ms. Koude cache en netwerkvolumes zijn niet gemeten.
- Het `.icon`-formaat: het sjabloon van Xcode onder `Templates/File Templates/macOS/Resource/Icon Composer Icon.xctemplate`. `ictool` in Icon Composer rendert een `.icon` naar PNG.
- Niet getest: TCC-gedrag na herinstallatie, het naar voren halen na een echte sneltoets, en het icoon in de Dock.
- `swift package init` op deze machine geeft tools-versie 6.4 en Swift Testing. Zonder `platforms` bouwt een target voor macOS 14, dus `Package.swift` zet het platform op macOS 27.
- SwiftUI `Table` bij veel rijen: https://developer.apple.com/forums/thread/784845 en https://developer.apple.com/forums/thread/765653
- TCC en signing-identiteit: https://developer.apple.com/forums/thread/795739
- App-bundel bouwen vanuit SwiftPM: https://samasaur1.github.io/blog/graphical-macos-apps-with-spm
- SwiftUI en AppKit in macOS 27: https://mjtsai.com/blog/2026/06/19/swiftui-in-appleos-27

---

## Implementation Units

| # | Task | Touches | Depends on |
|---|------|---------|------------|
| U1 | Projectskelet en build | `Package.swift`, `VERSION`, `runlocal.sh`, `scripts/build_app.sh`, `Resources/Info.plist`, `.gitignore`, `Sources/FilebrowserCore/FileItem.swift`, `Sources/Filebrowser/main.swift`, `Sources/Filebrowser/AppDelegate.swift`, `Tests/FilebrowserCoreTests/FileItemTests.swift` | - |
| U2 | Lijsten, sorteren, opmaken | `Sources/FilebrowserCore/DirectoryLister.swift`, `ItemSorter.swift`, `ItemFormatter.swift` en hun tests | U1 |
| U3 | Filter | `Sources/FilebrowserCore/ItemFilter.swift`, `Tests/FilebrowserCoreTests/ItemFilterTests.swift` | U1 |
| U4 | Padaanvulling en chmod-parser | `Sources/FilebrowserCore/PathCompleter.swift`, `ChmodParser.swift` en hun tests | U1 |
| U5 | BrowserState en geschiedenis | `Sources/FilebrowserCore/BrowserState.swift`, `NavigationHistory.swift` en hun tests | U2, U3 |
| U6 | File-operaties en directory size | `Sources/FilebrowserCore/FileOperations.swift`, `CopyNaming.swift`, `DirectorySizer.swift` en hun tests | U4 |
| U7 | Kopieer- en verplaatsmotor | `Sources/FilebrowserCore/CopyEngine.swift`, `TransferPlanner.swift` en hun tests | U6 |
| U8 | Meekijken met de map | `Sources/FilebrowserCore/DirectoryWatcher.swift`, `Tests/FilebrowserCoreTests/DirectoryWatcherTests.swift` | U1 |
| U9 | Instellingen | `Sources/FilebrowserCore/SettingsStore.swift`, `Tests/FilebrowserCoreTests/SettingsStoreTests.swift` | U1 |
| U10 | Window, lijst en haakjes | `Sources/Filebrowser/AppDelegate.swift`, `MainMenu.swift`, `BrowserWindowController.swift`, `FileTableView.swift`, `PathBarView.swift`, en als stub `FileTableView+Keyboard.swift`, `FileTableView+DragDrop.swift`, `FavoritesBarView.swift`, `PreviewPaneController.swift`, `ItemActions.swift`, `ContextMenuBuilder.swift`, `TransferActions.swift`, `OperationCenter.swift` | U5, U8, U9 |
| U19 | Toetsroute | `Sources/Filebrowser/FileTableView+Keyboard.swift` | U10 |
| U11 | Pad bewerken | `Sources/Filebrowser/PathBarView.swift` | U4, U19 |
| U12 | Preview, Quick Look en Get info | `Sources/Filebrowser/PreviewPaneController.swift`, `MetadataView.swift`, `InfoPanelController.swift` | U19 |
| U13 | Favorietenbalk | `Sources/Filebrowser/FavoritesBarView.swift` | U10 |
| U14 | Rechtermuis-menu en item-acties | `Sources/FilebrowserCore/MenuModel.swift`, `Tests/FilebrowserCoreTests/MenuModelTests.swift`, `Sources/Filebrowser/ContextMenuBuilder.swift`, `ItemActions.swift`, `InputSheets.swift` | U6, U7, U12 |
| U15 | Klembord, slepen en voortgang | `Sources/Filebrowser/TransferActions.swift`, `FileTableView+DragDrop.swift`, `OperationCenter.swift`, `OperationPanelController.swift`, `PathBarView.swift`, `FavoritesBarView.swift` | U7, U11, U13 |
| U16 | Sneltoets, instellingen en `open -a` | `Sources/Filebrowser/GlobalHotkey.swift`, `SettingsWindowController.swift`, `AppDelegate.swift` | U15 |
| U17 | Installeren, documentatie en acceptatie | `publish.sh`, `scripts/fb`, `docs/architecture.md`, `docs/acceptance.md` | U14, U16, U18 |
| U18 | App-icoon in `.icon`-formaat | `assets/AppIcon.icon/`, `scripts/build_app.sh` | U1 |

U2, U3, U4, U8, U9 en U18 kunnen na U1 naast elkaar. U19 en U13 kunnen na U10 naast elkaar, daarna U11 en U12. U14 en U15 raken geen gedeelde bestanden en kunnen naast elkaar zodra hun eigen afhankelijkheden klaar zijn. Na U10 bewerkt geen enkele unit `BrowserWindowController.swift`, `FileTableView.swift` of `MainMenu.swift`: U10 legt daar alle haakjes aan.

### U1. Projectskelet en build

- **Goal:** Een leeg window dat als gesigneerde `.app` start, met een werkende testrun.
- **Requirements:** R5 (basis), KTD2, KTD5, KTD6.
- **Dependencies:** geen.
- **Files:** `Package.swift`, `VERSION`, `runlocal.sh`, `scripts/build_app.sh`, `Resources/Info.plist`, `.gitignore`, `Sources/FilebrowserCore/FileItem.swift`, `Sources/Filebrowser/main.swift`, `Sources/Filebrowser/AppDelegate.swift`, `Tests/FilebrowserCoreTests/FileItemTests.swift`.
- **Approach:**
  1. `Package.swift` met tools-versie 6.4, platform macOS 27, Swift 6-taalmodus, library `FilebrowserCore`, executable `Filebrowser` met MainActor als standaardisolatie, en een testtarget.
  2. `FileItem`: `Sendable` waardetype met URL, naam, zoeknaam (KTD15), soort (directory, file, pakket, symlink naar directory, symlink naar file, kapotte symlink), wijzigingsdatum, logische grootte en verborgen-vlag.
  3. `scripts/build_app.sh <debug|release>` bouwt, zet de bundel in `.build/Filebrowser.app` in elkaar, kopieert `assets/icon.icns` en signeert met de eerste Apple Development-identiteit uit de keychain. Een bestaande bundel wordt eerst weggehaald, niet overschreven (KTD6). Ontbreekt die identiteit of is `VERSION` leeg, dan stopt het script met een foutmelding.
  4. `runlocal.sh` roept het buildscript aan met `debug` en opent de app.
  5. `Resources/Info.plist` met bundle-ID, pakkettype, versie uit `VERSION`, minimale systeemversie 27.0, `CFBundleIconFile` en de usage descriptions voor Desktop, Documents, Downloads, verwisselbare volumes, netwerkvolumes en file providers zoals iCloud Drive.
- **Execution note:** Vooral packaging; bewijs is een smoke-run van de gebouwde app, niet unit-dekking.
- **Test scenarios:**
  - `FileItem` voor een directory, een file, een `.app`-pakket en een kapotte symlink krijgt de juiste soort.
  - `swift test` draait groen met Swift Testing.
  - `./runlocal.sh` opent een leeg window met de titel Filebrowser en het icoon in de Dock.
  - `codesign -dv` op de bundel toont de Apple Development-identiteit en het vaste bundle-ID.
  - De designated requirement van de bundel bevat geen `cdhash`.
  - De zoeknaam van een `FileItem` met de naam `Éclair.TXT` in NFD is `eclair.txt`.
  - Het buildscript met een lege `VERSION` stopt met een foutmelding en maakt geen bundel.
- **Verification:** De app start vanuit de bundel, twee opeenvolgende builds hebben dezelfde signing-identiteit.

### U2. Lijsten, sorteren, opmaken

- **Goal:** Een map omzetten naar een gesorteerde lijst `FileItem`s met weergavetekst per kolom.
- **Requirements:** R6, R7, R9 (sorteerlogica), R12, R21, R22, AS8, AS11, KTD15, KTD21. Covers AE9.
- **Dependencies:** U1.
- **Files:** `Sources/FilebrowserCore/DirectoryLister.swift`, `Sources/FilebrowserCore/ItemSorter.swift`, `Sources/FilebrowserCore/ItemFormatter.swift`, `Tests/FilebrowserCoreTests/DirectoryListerTests.swift`, `Tests/FilebrowserCoreTests/ItemSorterTests.swift`, `Tests/FilebrowserCoreTests/ItemFormatterTests.swift`.
- **Approach:** `DirectoryLister` leest als afbreekbare taak met alle resource keys in één aanroep, bepaalt alleen voor symlinks het doel, sorteert, en geeft gesorteerde items of een getypeerde fout terug: geen rechten (ook `EPERM` van TCC), bestaat niet, geen directory, afgebroken. `ItemSorter` neemt kolom en richting en houdt de groep directories boven de groep files. `ItemFormatter` levert naam met suffix, datum en KB.
- **Execution note:** Test-first tegen een tijdelijke map per test.
- **Test scenarios:**
  - Covers AE9. Een file van 1.234.567 bytes, gewijzigd op 3 maart 2026 09:05, geeft `03-03-2026 09:05` en `1.206`.
  - Een file van 1 byte geeft `1`, een leeg file `0`, een file van 1.024 bytes `1`, van 1.025 bytes `2`.
  - Een directory krijgt `/` en een lege grootte; een symlink naar een file krijgt `@`; een symlink naar een directory krijgt alleen `@` en staat bij de directories; een `.app` staat bij de files zonder `/` en zonder grootte.
  - Een symlink zonder bestaand doel krijgt de soort kapotte symlink.
  - Standaardvolgorde: `alpha/`, `Beta/`, `a.txt`, `B.txt`, `file2.txt`, `file10.txt`.
  - Sorteren op datum aflopend zet de nieuwste directory boven de oudste directory, en alle directories boven alle files.
  - Sorteren op grootte oplopend en aflopend houdt de directories bovenaan.
  - Een map zonder leesrechten (chmod 000) geeft de fout geen rechten, geen lege lijst.
  - Een pad dat niet bestaat geeft de fout bestaat niet.
  - Een lege map geeft een lege lijst zonder fout.
  - Een naam met een NFD-teken (`é` als e plus accent) wordt gelezen en gesorteerd zonder crash.
  - Een afgebroken lijsting van een grote map geeft de fout afgebroken en geen items.
  - Benchmark in release: lijsten en sorteren van 10.000 en 100.000 lege files blijft binnen KTD21; het geheugen groeit bij 100.000 items hooguit 60 MB.
- **Verification:** Alle tests groen, inclusief de benchmark tegen KTD21.

### U3. Filter

- **Goal:** Uit een lijst items en een filtertekst de zichtbare items bepalen.
- **Requirements:** R8, R10, R11, AS9, KTD15, KTD21. Covers AE1, AE2, AE3.
- **Dependencies:** U1.
- **Files:** `Sources/FilebrowserCore/ItemFilter.swift`, `Tests/FilebrowserCoreTests/ItemFilterTests.swift`.
- **Approach:** Pure functie: items en filter erin, de indexen van de zichtbare items in dezelfde volgorde eruit. Ze vergelijkt alleen op de zoeknaam en normaliseert zelf niets. Volgorde van de regels staat in AS9.
- **Execution note:** Test-first.
- **Test scenarios:**
  - Covers AE1. `Pictures/`, `proj/`, `Public/`, `Desktop/`, `Applications/`: filter `p` geeft de eerste drie, `pr` alleen `proj/`.
  - Covers AE2. Twee namen met een datum vooraan: filter `req` geeft alleen de naam die `req` bevat.
  - Covers AE3. `.zshrc` en `.claude/` naast gewone namen: leeg filter toont geen van beide, `.` toont alleen die twee, `.z` alleen `.zshrc`.
  - Filter `P` en `p` geven hetzelfde resultaat.
  - Filter `zsh` vindt `.zshrc` niet.
  - Filter `e` matcht een naam die met `é` in NFD begint.
  - Een filter met een spatie (`mijn d`) matcht `mijn document.txt`.
  - Een filter dat nergens voorkomt geeft een lege lijst.
  - Een lege itemlijst met een leeg filter geeft een lege lijst.
  - Begint minstens één naam met het filter, dan vallen namen die het alleen bevatten af.
  - Benchmark in release: 10.000 en 100.000 items filteren, ook met de terugval op deel-van-de-naam, blijft binnen KTD21.
- **Verification:** Alle tests groen, inclusief de benchmark tegen KTD21.

### U4. Padaanvulling en chmod-parser

- **Goal:** De twee tekstparsers die de UI nodig heeft: een getypt pad uitwerken en aanvullen, en een chmod-invoer omzetten naar een nieuwe modus.
- **Requirements:** R3, R4, R32, AS20. Covers AE12.
- **Dependencies:** U1.
- **Files:** `Sources/FilebrowserCore/PathCompleter.swift`, `Sources/FilebrowserCore/ChmodParser.swift`, `Tests/FilebrowserCoreTests/PathCompleterTests.swift`, `Tests/FilebrowserCoreTests/ChmodParserTests.swift`.
- **Approach:** `PathCompleter` breidt `~` uit, en vult het laatste padonderdeel aan tot het langste gedeelde begin van de passende namen in de bovenliggende map; één passende directory krijgt een `/` erachter. `ChmodParser` neemt de huidige modus, de umask en de invoer, en geeft de nieuwe modus of een fout.
- **Execution note:** Test-first.
- **Test scenarios:**
  - Covers AE12. `~/pr` met alleen `proj` wordt `~/proj/`; `~/P` met `Pictures` en `Public` blijft `~/P`.
  - `~/Pi` met `Pictures` en `Pixels` wordt `~/Pi`; met `Pictures` en `Picasso` wordt `~/Pic`.
  - `~` alleen wordt de home directory; `~/` blijft staan.
  - Aanvullen negeert hoofdletters bij het zoeken en neemt de schrijfwijze van de schijf over.
  - Een pad waarvan de bovenliggende map niet bestaat blijft ongewijzigd.
  - `644` op modus 755 geeft 644; `0755` geeft 755.
  - `+x` op 644 met umask 022 geeft 755; `u+x` op 644 geeft 744; `go-w` op 666 geeft 644; `a=r` geeft 444; `u+x,g-w` past beide toe.
  - `888`, `u+q`, een lege invoer en alleen spaties geven een fout.
  - `4755` zet de setuid-bit.
- **Verification:** Alle tests groen; de uitkomsten van de symbolische gevallen zijn gelijk aan wat `chmod` in de shell op een testbestand doet.

### U5. BrowserState en geschiedenis

- **Goal:** De toestandsmachine van een window: getoonde map, items, filter, focustoestand, selectie, sortering en geschiedenis.
- **Requirements:** R9 (sorteerinvoer), R10, R14, R15, R16, R17, R18, R19, R20, R21, R22, R24, AS2, AS3, AS7, AS8, AS10, AS12, AS13, AS25, AS26, AS28, KTD3, KTD4, KTD20, KTD21. Covers F1, AE4, AE5, AE6, AE11, AE13.
- **Dependencies:** U2, U3.
- **Files:** `Sources/FilebrowserCore/BrowserState.swift`, `Sources/FilebrowserCore/NavigationHistory.swift`, `Tests/FilebrowserCoreTests/BrowserStateTests.swift`, `Tests/FilebrowserCoreTests/NavigationHistoryTests.swift`.
- **Approach:** KTD4 beschrijft eigendom, Laden en type-select; het Keyboard contract is de specificatie per toets. Het lijsten zelf zit niet in `BrowserState`: de schil roept `DirectoryLister` aan en levert de uitkomst aan. `NavigationHistory` is een terug- en vooruitstapel per window.
- **Technical design:** Richtinggevend, geen specificatie.

```text
Invoer
  toets(teken of opdracht, herhaald?)      -> effecten
  commando(soort)                          -> effecten    // Cmd-combinaties via het menu
  gebruikerSelecteerde(urls)                               // muis, rechtermuis, tabel-eigen navigatie
  sorteerOp(kolom)
  itemsBinnen(items, volgnummer)                           // na navigeren of herlijsten
  lijstingMislukt(fout, volgnummer)

Uitvoer
  effecten: lijst(url, volgnummer), open(urls), quickLook, startRename(url),
            scrolNaar(url), melding(tekst), breekLijstingAf, niets
  zichtbareRijen                           // indexen, filter toegepast
  selectie                                 // URL's
  previewDoel                              // selectie, of bovenste rij in Filter (AS25)
  commandoDoelen                           // selectie, of bovenste rij bij niet-leeg filter (AS2)
```

- **Execution note:** Test-first; elke rij van het Keyboard contract die `BrowserState` beslist krijgt minstens één test. Dat zijn alle rijen behalve Tab, Cmd+V, Cmd+Option+V, Cmd+L en Cmd+N.
- **Test scenarios:**
  - Covers F1 / AE1. In home: `p`, `r`, `/` geeft het effect lijst `proj` en een leeg filter, zodat de padbalk `~/proj/` toont in plaats van `~/pr`.
  - Covers AE4. Filter `pr`: drie losse aanslagen Backspace geven `p`, leeg, en dan het effect lijst `/Users`.
  - Covers AE5. Filter `p` met `Pictures/` en `plan.md` zichtbaar: `/` navigeert naar `Pictures`. Filter `pl` met alleen `plan.md`: `/` geeft niets.
  - Covers AE6. Focus in lijst met `alpha.txt` en `beta.txt`: `b` selecteert `beta.txt`; het filter blijft leeg en beide items blijven zichtbaar.
  - Covers AE11. In `/Applications` met filter `saf`: Enter geeft open `Safari.app`, `/` geeft niets.
  - Covers AE13. Focus in lijst op `foto.jpg`: spatie geeft Quick Look. Focus op filter `mijn`: spatie maakt het filter `mijn `.
  - Type-select: `b`, `e` binnen een seconde zoekt op `be`; `b`, anderhalve seconde wachten op de testklok, `a` zoekt op `a`.
  - Herhaling: filter `pr` en een ingehouden Backspace (één aanslag plus tien herhalingen) eindigt met een leeg filter in dezelfde map; een nieuwe aanslag gaat naar de parent.
  - Herhaling: een ingehouden pijl omlaag verplaatst de selectie wel per herhaling.
  - Backspace in `/` met leeg filter geeft niets.
  - Enter bij een lege gefilterde lijst geeft niets.
  - Pijl omlaag vanaf het filter selecteert rij 1; pijl omhoog vanaf rij 1 wist de selectie en zet de focus op het filter; pijl omlaag bij een lege lijst doet niets.
  - Escape in de lijst met filter `p` maakt het filter leeg en zet de focus op het filter.
  - Laden: navigeer, typ `p` en `/` voordat de items binnen zijn, lever dan de items aan: de toestand eindigt in het laden van de eerste map die met `p` begint.
  - Laden: `p`, `/`, `s`, `/` in de wachtrij: na de eerste lijsting wordt `p`, `/` afgespeeld en gaan `s`, `/` mee naar de tweede lijsting.
  - Laden: navigeer A, B, A snel achter elkaar; het antwoord van de eerste lijsting van A komt na dat van B binnen en wordt genegeerd op zijn volgnummer.
  - Laden: 70 toetsen in de wachtrij bewaart de eerste 64.
  - Laden: Escape geeft het effect breek lijsting af, laat de vorige map staan en zet niets in de geschiedenis.
  - Laden: de commandodoelen en het previewdoel zijn leeg; het commando naar de prullenbak geeft niets.
  - Lijsting mislukt met geen rechten: de map is de nieuwe map, de lijst is leeg met de melding uit R12, en de geschiedenis heeft een nieuw item.
  - Lijsting mislukt met bestaat niet: de oude map en zijn items blijven staan, er komt een melding, en de wachtrij is leeg.
  - Filter `p`, invoer gebruiker selecteerde rij 3: de focus staat in de lijst, het filter is nog `p`, de commandodoelen zijn rij 3 en spatie geeft Quick Look.
  - Invoer gebruiker selecteerde niets (klik op het lege vlak) wist de selectie en zet de focus op het filter.
  - Twee files en een directory geselecteerd: Enter geeft open voor de twee files en geen navigatie; `/` geeft niets.
  - Sorteer op datum, nog eens: de zichtbare rijen staan nieuwste eerst en de selectie volgt het item, niet de rij.
  - Enter op een symlink naar een directory navigeert naar het logische pad; Backspace daarna gaat terug naar de map met de symlink.
  - Enter op een kapotte symlink geeft het effect melding.
  - Na Backspace-naar-parent volgt het effect scrol naar de map waar HP vandaan kwam, zonder selectie.
  - Navigeren A, B, C, dan terug, terug, vooruit staat op B; daarna naar D navigeren gooit C weg.
  - Terug bij een lege geschiedenis geeft niets.
  - De commandodoelen zijn leeg bij focus op filter met leeg filter, de bovenste rij bij filter `p`, en de selectie bij focus in lijst.
  - Herlijsten na een externe wijziging behoudt filter en focustoestand; is het geselecteerde item weg, dan is het item op dezelfde index geselecteerd.
  - Een filter `.` toont verborgen items en `/` opent de eerste verborgen directory.
  - Benchmark in release: een toets en nieuwe items verwerken bij 10.000 items blijft binnen KTD21.
- **Verification:** Alle tests groen; elke rij die `BrowserState` beslist is in de testnamen terug te vinden.

### U6. File-operaties en directory size

- **Goal:** Alle enkelvoudige operaties op de schijf, zonder UI.
- **Requirements:** R28 (New folder, New file), R31, R32, R33, R34, R35, R38 (Compress), AS4, AS17, AS18, AS20, AS21, AS22. Covers AE7 (prullenbak), AE8.
- **Dependencies:** U4.
- **Files:** `Sources/FilebrowserCore/FileOperations.swift`, `Sources/FilebrowserCore/CopyNaming.swift`, `Sources/FilebrowserCore/DirectorySizer.swift`, `Tests/FilebrowserCoreTests/FileOperationsTests.swift`, `Tests/FilebrowserCoreTests/CopyNamingTests.swift`, `Tests/FilebrowserCoreTests/DirectorySizerTests.swift`.
- **Approach:** `FileOperations` biedt: map maken, leeg file maken, hernoemen, naar de prullenbak, definitief verwijderen, symlink maken, modus zetten en comprimeren met `ditto`. Hernoemen is een exclusieve rename en overschrijft dus nooit. Naar de prullenbak gaat via `FileManager.trashItem` en onderscheidt de fout "volume heeft geen prullenbak" van andere fouten (AS17). Comprimeren schrijft naar een tijdelijke naam, controleert de exitstatus van `ditto` en plaatst het resultaat met een exclusieve rename; een half archief wordt opgeruimd. Elke functie geeft een getypeerde fout terug. `CopyNaming` levert de eerstvolgende vrije naam volgens Finder en wordt door U7 gebruikt voor Keep Both en Duplicate. `DirectorySizer` telt asynchroon, meldt tussenstanden en is af te breken.
- **Execution note:** Test-first tegen tijdelijke mappen. Leg de Finder-namen eerst vast door in Finder te dupliceren en te comprimeren, en gebruik die als verwachte waarden.
- **Test scenarios:**
  - Covers AE8. Symlink op `tool` met pad `bin/tool` in een tijdelijke map: daarna is `bin/tool` een symlink met een absoluut doel.
  - Symlink naar een pad dat al bestaat geeft een fout en laat het bestaande item ongemoeid; een ontbrekende bovenliggende map geeft een fout.
  - Covers AE7. Een file naar de prullenbak is weg uit de map en de functie geeft de nieuwe plek terug.
  - New folder met een bestaande naam geeft een fout; met een naam met `/` ook.
  - Hernoemen naar een bestaande naam geeft een fout en verandert niets; hernoemen naar dezelfde naam met andere hoofdletters slaagt.
  - Verschijnt de doelnaam tussen controle en rename, dan faalt hernoemen en zijn beide files intact.
  - Naar de prullenbak met een nagebootste fout "geen prullenbak" geeft die specifieke fout terug; met een rechtenfout een gewone fout.
  - Definitief verwijderen van een symlink laat het doel staan.
  - Comprimeren met een falende `ditto` laat geen zip en geen tijdelijk bestand achter.
  - Modus zetten met `u+x` op een file van 644 geeft 744 op de schijf; op een directory verandert de inhoud niet mee.
  - `CopyNaming`: `a.txt` wordt `a copy.txt`, daarna `a copy 2.txt`; een map `proj` wordt `proj copy`; `archive.tar.gz` volgt wat Finder ervan maakt.
  - Comprimeren van een file geeft `<naam>.zip` naast het origineel, van een map ook; een tweede keer de eerstvolgende vrije naam volgens Finder.
  - Comprimeren van drie items geeft één `Archive.zip` met alle drie erin; een tweede keer `Archive 2.zip`.
  - Modus zetten met `+x` op drie files past elk file aan; is één ervan niet te wijzigen, dan slagen de andere twee en noemt de fout dat ene file.
  - Directory size van een map met drie files en een submap is de som van alles; een symlink naar een grote map telt niet mee.
  - Directory size meldt minstens één tussenstand bij een map met veel files en stopt na afbreken zonder eindwaarde.
  - Directory size op een map met een onleesbare submap geeft de som van de rest en meldt dat een deel is overgeslagen.
- **Verification:** Alle tests groen.

### U7. Kopieer- en verplaatsmotor

- **Goal:** Meerdere items kopiëren, verplaatsen of dupliceren zonder dat er ooit ongevraagd iets wordt overschreven of een bron verdwijnt die niet veilig is aangekomen.
- **Requirements:** R38 (Duplicate), R39, R42, R43, R44, AS14, AS15, AS27, KTD8.
- **Dependencies:** U6.
- **Files:** `Sources/FilebrowserCore/CopyEngine.swift`, `Sources/FilebrowserCore/TransferPlanner.swift`, `Tests/FilebrowserCoreTests/CopyEngineTests.swift`, `Tests/FilebrowserCoreTests/TransferPlannerTests.swift`.
- **Approach:** `TransferPlanner` beslist per item: kopiëren, verplaatsen, overslaan of weigeren, volgens R42 en AS14. Hij vraagt volume en file-ID op via een injecteerbare functie en rekent verder puur. `CopyEngine` voert het plan uit buiten de main actor volgens KTD8, vraagt bij een conflict via een async callback om een keuze, meldt voortgang in bytes en is af te breken.
- **Execution note:** Test-first, de veiligheidsscenario's eerst. `CopyEngine` heeft een injecteerbare vlag om klonen uit te zetten: de scenario's voor annuleren, bytevoortgang en hoofdletterconflict draaien met klonen aan en uit.
- **Test scenarios:**
  - Planner: slepen binnen hetzelfde volume geeft verplaatsen; naar een ander volume kopiëren; met Option altijd kopiëren.
  - Planner: plakken in de bronmap geeft kopiëren met een `copy`-naam; verplaatsen naar de eigen map geeft overslaan; een map naar een eigen submap geeft weigeren.
  - Planner: bron en bestemming die via een symlink hetzelfde item zijn geven overslaan, ook als de paden verschillen.
  - Planner: Replace van een map die de bron bevat geeft weigeren.
  - Kopiëren van een file en een map met inhoud zet beide op de bestemming met dezelfde inhoud, rechten en extended attributes.
  - Een symlink wordt als symlink gekopieerd, ook als hij het bovenste item is; bij verplaatsen verhuist de link en blijft het doel ongemoeid.
  - Kopieer `a.txt` waar `A.TXT` staat, met klonen aan en uit: de conflictvraag komt en de inhoud van `A.TXT` is onveranderd tot Replace.
  - Verschijnt de eindnaam na de conflictcontrole maar vóór de plaatsing, dan wordt er niets overschreven en komt de conflictvraag opnieuw.
  - Replace op een file en op een map: het origineel ligt in de prullenbak en het nieuwe item staat onder de naam. Een file dat alleen in de oude map stond is uit de bestemming weg en zit in de prullenbak.
  - Een Replace die vóór de plaatsing wordt afgebroken laat de bestemming ongewijzigd en geen tijdelijk item achter.
  - Skip laat de bestemming staan; Keep Both maakt een `copy`-naam; Stop breekt af en laat de eerder verwerkte items staan.
  - "Voor alle" na het eerste conflict vraagt bij het tweede conflict niet opnieuw.
  - Verplaatsen binnen een volume laat de bron verdwijnen en overschrijft geen bestaande naam.
  - Verplaatsen tussen volumes met één onleesbaar file in de boom: de bron is compleet, er staat geen item op de bestemming, en het item staat in het overzicht.
  - Verplaatsen tussen volumes waarbij de bron tijdens de kopie een file erbij krijgt: dat file blijft in de bron staan.
  - Annuleren tijdens een grote kopie verwijdert alleen het tijdelijke item; eerder afgeronde items blijven.
  - Een boom met een FIFO: de FIFO is overgeslagen en gemeld, de rest is gekopieerd, en de kopie blijft niet hangen.
  - Twee hard links naar hetzelfde file komen als twee namen aan.
  - Een bron die verdwenen is geeft een fout voor dat item en de rest loopt door; het resultaat somt de mislukte items op.
  - Een bestemming zonder schrijfrechten geeft per item een fout en laat geen tijdelijk item achter.
  - Voortgang loopt op tot het totaal aantal bytes en eindigt op 100 procent, met klonen aan en uit.
  - Dupliceren van een file en van een directory met inhoud maakt een kopie met de Finder-naam uit `CopyNaming`.
- **Verification:** Alle tests groen. Geen enkel scenario laat een tijdelijk item achter of wijzigt een bestaand item zonder dat Replace is gekozen.

### U8. Meekijken met de map

- **Goal:** Een melding als de inhoud van de getoonde map verandert of de map verdwijnt.
- **Requirements:** R13, AS13, KTD7.
- **Dependencies:** U1.
- **Files:** `Sources/FilebrowserCore/DirectoryWatcher.swift`, `Tests/FilebrowserCoreTests/DirectoryWatcherTests.swift`.
- **Approach:** Eén FSEvents-stream per watcher met een latency van ongeveer 0,2 seconde en root-bewaking. Events uit onderliggende mappen worden genegeerd. De watcher meldt alleen "gewijzigd" of "map weg" en houdt minstens 0,5 seconde tussen twee meldingen gewijzigd aan, waarbij de laatste wijziging altijd nog een melding krijgt (KTD7).
- **Test scenarios:**
  - Een file aanmaken in de bewaakte map geeft binnen een seconde één melding gewijzigd.
  - Hernoemen, verwijderen en de inhoud van een bestaand file wijzigen geven elk een melding.
  - Tien files kort na elkaar aanmaken geeft hooguit twee meldingen.
  - 200 files aanmaken verspreid over 2 seconden geeft hooguit 6 meldingen, en de laatste komt na het laatste file.
  - Een wijziging twee niveaus dieper geeft geen melding.
  - De bewaakte map verwijderen geeft de melding map weg.
  - Na stoppen komt er geen melding meer.
- **Verification:** Alle tests groen, ook drie keer achter elkaar gedraaid.

### U9. Instellingen

- **Goal:** Favorieten, sortering per map en de sneltoets bewaren en wijzigingen aan alle windows melden.
- **Requirements:** R9 (onthouden), R27 (bewaren), R48 (instelbaar), AS23, KTD14. Covers AE10 (opslag).
- **Dependencies:** U1.
- **Files:** `Sources/FilebrowserCore/SettingsStore.swift`, `Tests/FilebrowserCoreTests/SettingsStoreTests.swift`.
- **Approach:** Eén klasse rond een injecteerbare `UserDefaults`, gebonden aan de main actor (KTD5). Elke wijziging geeft een notificatie met het soort wijziging.
- **Test scenarios:**
  - Covers AE10. Sortering datum aflopend bewaren voor `Downloads`: opvragen voor `Downloads` geeft die terug, voor home de standaard naam oplopend.
  - Een favoriet toevoegen komt achteraan; dezelfde map twee keer toevoegen geeft één favoriet; verwijderen haalt hem weg.
  - Een nieuwe `SettingsStore` op dezelfde defaults leest favorieten, sortering en sneltoets terug.
  - Een wijziging geeft precies één notificatie.
  - Lege defaults geven geen favorieten en de standaardsneltoets uit KTD12.
  - Een beschadigde waarde in de defaults geeft de standaard, geen crash.
- **Verification:** Alle tests groen.

### U10. Window, lijst en haakjes

- **Goal:** Een werkend window dat met de muis te bedienen is: lijst, padbalk als weergave, sortering, meekijken en meerdere windows. Plus alle aansluitpunten waar latere units op inhaken.
- **Requirements:** R1, R2, R5, R6, R7, R9, R11, R12, R13, R20, R45 (selecteren), R46, R47, AS1, AS6, AS7, AS12, AS13, AS19 (rechtermuis selecteert), AS25, KTD1, KTD4, KTD7, KTD9, KTD17, KTD21. Covers AE10.
- **Dependencies:** U5, U8, U9.
- **Files:** `Sources/Filebrowser/AppDelegate.swift`, `Sources/Filebrowser/MainMenu.swift`, `Sources/Filebrowser/BrowserWindowController.swift`, `Sources/Filebrowser/FileTableView.swift`, `Sources/Filebrowser/PathBarView.swift`, en als stub `Sources/Filebrowser/FileTableView+Keyboard.swift`, `Sources/Filebrowser/FileTableView+DragDrop.swift`, `Sources/Filebrowser/FavoritesBarView.swift`, `Sources/Filebrowser/PreviewPaneController.swift`, `Sources/Filebrowser/ItemActions.swift`, `Sources/Filebrowser/ContextMenuBuilder.swift`, `Sources/Filebrowser/TransferActions.swift`, `Sources/Filebrowser/OperationCenter.swift`.
- **Approach:**
  1. Bouw de schil kaal: window met standaard toolbar, daaronder de plek voor de favorietenbalk, en een split view met lijst en preview pane. Automatische window-tabs staan uit. Vergelijk naast Finder in licht en donker voordat er inhoud in komt.
  2. `MainMenu` bouwt het hele menu in code, want zonder nib bestaat alleen een leeg app-menu: Afsluiten, het Bewerken-menu met de standaardselectors, het Window-menu, Instellingen (Cmd+,) en alle items uit het Keyboard contract (KTD20). Acties die nog niemand afhandelt blijven vanzelf uitgeschakeld.
  3. `BrowserWindowController` heeft één renderroutine die de toestand van `BrowserState` naar tabel, padbalk en statusregel schrijft (KTD4), en één invoerpunt waar muis, kolomkoppen en straks toetsen binnenkomen. `FileTableView` meldt klikken, Shift- en Cmd-klikken en rechtermuis als selectie-invoer; rechtermuis buiten de selectie selecteert eerst die rij.
  4. Lijsten en meekijken volgen KTD7: de watcher start vóór de lijsting, er loopt hooguit één lijsting per window, en een antwoord met een oud volgnummer vervalt. Bij het sluiten van een window: lijsting afbreken, watcher stoppen, luisteraars op `SettingsStore` weghalen, de Quick Look-rol loslaten en het window uit de lijst van `AppDelegate` halen.
  5. `PathBarView` toont klikbare padonderdelen met het filter erachter (AS1). Meldingen volgen KTD17.
  6. De stubs krijgen hun definitieve plek en aanroep, zodat latere units alleen hun eigen bestand vullen. De haakjes:
     - Toetsen: `FileTableView+Keyboard` krijgt elke toets en levert die af bij het invoerpunt.
     - Acties: de controller biedt `ItemActions` en `TransferActions` aan als extra doelen in de responder chain, inclusief het aan- en uitzetten van menu-items.
     - Navigeren: één ingang "ga naar deze URL en selecteer daarna eventueel dit item", voor padbalk, favorieten, Show Package Contents en selecteren na aanmaken of hernoemen.
     - Focus terug naar de lijst: aan te roepen door padbewerking, invoervelden en de preview pane. Knoppen in de balken weigeren de first responder.
     - Statusregel: één aanroep om een melding te tonen.
     - Contextmenu: de tabel vraagt `ContextMenuBuilder` om een menu.
     - Quick Look: de rol van het window stuurt door naar `PreviewPaneController`.
     - Slepen: sleepbron en dropvalidatie sturen door naar `FileTableView+DragDrop`.
     - Rename: het effect start rename opent de naamcel; het resultaat gaat naar `ItemActions`, die accepteert of weigert (AS18). Zolang een naamcel open is wacht een herlijsting met de tabel verversen (AS12).
     - Operaties: `AppDelegate` bezit `OperationCenter` en kan opvragen of er iets loopt.
  7. Frame-autosave op het window en positie-autosave op de split view.
- **Test scenarios:** In de draaiende app.
  - Start: het window toont home, gesorteerd volgens R6, met datum en grootte volgens R7.
  - Dubbelklik op een directory navigeert, op een file opent hij in het standaardprogramma; het Ga-menu heeft Terug en Vooruit en die werken per window.
  - Klik op een padonderdeel springt naar die map en scrolt de map waar je vandaan kwam in beeld.
  - Covers AE10. Sorteer `Downloads` op datum, twee keer klikken, ga weg en kom terug: de sortering staat er nog; home is alfabetisch.
  - Klik op een rij selecteert hem; Shift-klik en Cmd-klik selecteren meerdere rijen; een klik op het lege vlak wist de selectie.
  - Een map zonder rechten toont de melding uit R12; een lege map toont de tekst uit R11.
  - Maak in de terminal een file aan in de getoonde map: de rij verschijnt zonder dat scrollpositie en selectie veranderen.
  - Laat in de terminal een lus 200 files in de getoonde map aanmaken: de lijst blijft scrollbaar en het processorgebruik blijft onder een halve kern.
  - Verwijder in de terminal de getoonde map: het window gaat naar de bovenliggende map en toont een melding op de statusregel.
  - Cmd+N opent een tweede window in home; navigeren in het ene verandert het andere niet.
  - Sluit een window terwijl een map met 100.000 files nog laadt: geen crash, en in Activity Monitor loopt geen lijsting door.
  - Verplaats en vergroot het window, versleep de scheiding, sluit af en start opnieuw: frame en breedte zijn terug.
  - Sluit het laatste window: de app blijft actief; een klik op het Dock-icoon opent een nieuw window.
  - Een map met 10.000 files verschijnt binnen 300 ms en scrolt zonder gemiste frames (KTD21).
  - Licht en donker volgen de systeeminstelling; toolbar en split view hebben het glas-uiterlijk van Finder.
- **Verification:** `swift build` zonder waarschuwingen over concurrency; alle scenario's lukken in de gebouwde app; de kerntests blijven groen. Elk haakje uit stap 6 heeft een aanroep in een van de drie hub-bestanden.

### U19. Toetsroute

- **Goal:** Elke toets en elk menucommando bereikt `BrowserState` langs één route, zodat de app met het toetsenbord te bedienen is.
- **Requirements:** R10, R14 tot en met R19, R21, R22, AS1, AS3, AS10, AS25, AS28, KTD3, KTD4, KTD20, KTD21. Covers F1.
- **Dependencies:** U10.
- **Files:** `Sources/Filebrowser/FileTableView+Keyboard.swift`.
- **Approach:** KTD20 is de specificatie. De eerste stap is een proef: komt `é` via Option+E als één teken aan. Daarna de opdrachten, de herhaalvlag en het doorsturen van de standaardselectors naar de commando-ingang.
- **Execution note:** Begin met de proef op samengestelde tekens; lukt die niet met het tekstinvoerprotocol, stop en meld het (zie Stop conditions).
- **Test scenarios:** In de draaiende app.
  - Covers F1. Start, typ `p`, `r`, `/`: het window toont `proj`, de padbalk toont `~/proj/`, het filter is leeg.
  - Het filter staat tijdens het typen geaccentueerd achter het pad en verdwijnt na Escape. De bovenste rij is licht gemarkeerd.
  - Option+E gevolgd door `e` zet `é` in het filter.
  - Typ `p`, klik op de derde rij: die is geselecteerd, het filter staat er nog, en de padbalk toont het nog steeds.
  - Pijl omlaag, Page Down en Shift-pijl werken in de lijst zoals in Finder; in de toestand Filter doen Page Down en Shift-pijl niets en piept er niets.
  - Houd Backspace ingedrukt met filter `proj`: het filter loopt leeg en de map blijft staan.
  - Typ direct na `/` twintig tekens met tien per seconde in een map die een seconde laadt: alle twintig staan in volgorde in het filter.
  - Escape tijdens het laden van een grote map gaat terug naar de vorige map.
  - Na 150 ms laden staat er een laadmelding op de statusregel.
  - Enter op een kapotte symlink toont een melding op de statusregel, die bij de volgende toets verdwijnt.
  - Cmd+A selecteert alle rijen en zet de focus in de lijst.
  - Een toets geeft binnen één frame nieuwe rijen bij 10.000 items (KTD21), gemeten met een signpost.
- **Verification:** Alle scenario's lukken; de kerntests blijven groen; `FileTableView.swift` is niet gewijzigd.

### U11. Pad bewerken

- **Goal:** Het pad als tekst bewerken met `~` en Tab-aanvulling.
- **Requirements:** R3, R4, AS5. Covers AE12.
- **Dependencies:** U4, U19.
- **Files:** `Sources/Filebrowser/PathBarView.swift`.
- **Approach:** Cmd+L of een klik op het lege deel wisselt de padonderdelen voor een tekstveld met het huidige pad, home afgekort tot `~`. Tab roept `PathCompleter` aan. Enter navigeert of toont een melding onder het veld. Escape herstelt de weergave.
- **Test scenarios:** In de draaiende app.
  - Covers AE12. Cmd+L, typ `~/pr`, Tab: het veld toont `~/proj/`. Typ `~/P`, Tab: het veld blijft `~/P`.
  - Enter op `~/proj` navigeert en zet de focus op het filter.
  - Enter op een pad dat niet bestaat toont een melding en laat de huidige map staan.
  - Enter op een pad naar een file navigeert naar de map van dat file en selecteert het.
  - Escape herstelt de padonderdelen zonder te navigeren.
  - Cmd+V in het veld plakt tekst, niet files.
  - Een pad met een afsluitende `/` en een pad met `..` worden opgelost naar de juiste map.
- **Verification:** Alle scenario's lukken; tijdens padbewerking gaat geen enkele toets naar het filter.

### U12. Preview, Quick Look en Get info

- **Goal:** De preview pane, Quick Look op spatie en het Get info-paneel.
- **Requirements:** R23, R24, R25, R28 en R30 (Get info), KTD11. Covers AE13.
- **Dependencies:** U19.
- **Files:** `Sources/Filebrowser/PreviewPaneController.swift`, `Sources/Filebrowser/MetadataView.swift`, `Sources/Filebrowser/InfoPanelController.swift`.
- **Approach:** `PreviewPaneController` volgt het previewdoel van `BrowserState` volgens KTD11. `MetadataView` is een bladview en mag SwiftUI zijn. Het window is databron en delegate van `QLPreviewPanel` via de responder chain. `InfoPanelController` toont `MetadataView` met de extra velden uit KTD11 in een zwevend paneel, één paneel per item.
- **Test scenarios:** In de draaiende app.
  - Covers AE13. Focus in lijst op een afbeelding: spatie opent Quick Look, nog een spatie sluit het. Focus op het filter: spatie komt in het filter.
  - Selecteer een afbeelding, een PDF, een tekstbestand en een map: de pane toont een voorvertoning en daaronder naam, soort, grootte en de drie datums.
  - Typ een filter: de pane volgt het bovenste item zonder dat de focus naar de lijst gaat.
  - Houd pijl omlaag 5 seconden ingedrukt over 50 files: daarna is het geheugen hooguit 50 MB gegroeid en was de main thread nooit langer dan 50 ms bezet, gemeten met de hang-detectie van Instruments.
  - Een lege lijst of geen selectie toont een lege pane zonder foutmelding.
  - Een kapotte symlink en een file zonder leesrechten tonen alleen de gegevens, geen crash.
  - Met Quick Look open wisselen de pijltjes het getoonde item.
  - Versleep de scheiding: de pane wordt breder en smaller, met een minimumbreedte.
  - Klik in de voorvertoning van een tekstbestand en typ daarna een letter: de letter komt in het filter.
  - Vergelijk de pane naast de preview van Finder voor dezelfde afbeelding: dezelfde kerngegevens staan erin.
- **Verification:** Alle scenario's lukken. Blijft `QLPreviewView` instabiel, dan schakelt de pane over op `QLThumbnailGenerator` en staat dat in `docs/architecture.md`.

### U13. Favorietenbalk

- **Goal:** Favoriete mappen tonen, aanklikken en verwijderen.
- **Requirements:** R26, R27 (verwijderen, bewaren, alle windows), AS13, AS23.
- **Dependencies:** U10.
- **Files:** `Sources/Filebrowser/FavoritesBarView.swift`.
- **Approach:** Een rij knoppen met de mapnaam, gevoed door `SettingsStore` en bijgewerkt op diens notificatie. Rechtermuis op een knop biedt Remove from favorites. Wat niet past staat in een menu aan het eind. Een favoriet waarvan de map weg is staat gedimd. Toevoegen via het rechtermuis-menu zit in U14, toevoegen door slepen in U15.
- **Test scenarios:** In de draaiende app, met favorieten vooraf in de defaults gezet.
  - Een klik op een favoriet navigeert en zet de focus op het filter.
  - Rechtermuis, Remove from favorites: de knop verdwijnt in alle open windows.
  - Na afsluiten en opnieuw starten staan de favorieten er in dezelfde volgorde.
  - Twintig favorieten in een smal window: de rest staat in het menu aan het eind en is daar aan te klikken.
  - Een favoriet naar een verwijderde map staat gedimd; een klik geeft een melding en laat de huidige map staan.
  - Zonder favorieten is de balk leeg en neemt hij geen extra hoogte in dan zijn vaste rij.
  - Twee favorieten met dezelfde mapnaam tonen bij aanwijzen elk hun volledige pad.
- **Verification:** Alle scenario's lukken.

### U14. Rechtermuis-menu en item-acties

- **Goal:** De menu's uit R28 tot en met R30 en R50 met al hun acties en sneltoetsen.
- **Requirements:** R21 (Show Package Contents), R27 (Add to favorites), R28 tot en met R38, R45 (Move to Trash), R50, AS2, AS4, AS17 tot en met AS21. Covers AE7, AE8.
- **Dependencies:** U6, U7, U12.
- **Files:** `Sources/FilebrowserCore/MenuModel.swift`, `Tests/FilebrowserCoreTests/MenuModelTests.swift`, `Sources/Filebrowser/ContextMenuBuilder.swift`, `Sources/Filebrowser/ItemActions.swift`, `Sources/Filebrowser/InputSheets.swift`.
- **Approach:**
  1. `MenuModel` is puur: soort van het aangeklikte item, aantal geselecteerde items en of de map in `/Volumes` staat erin; de lijst acties in volgorde eruit, met per actie aan of uit.
  2. `ContextMenuBuilder` maakt daar een `NSMenu` van. Uitwerpen en WezTerm starten zitten in `ItemActions`, omdat ze `NSWorkspace` nodig hebben (KTD2). Get directory size toont teller en totaal in een klein paneel met de mapnaam en een annuleerknop; sluiten breekt de telling af. Open with krijgt een submenu met de apps die het file kunnen openen.
  3. `ItemActions` implementeert de acties bovenop `FileOperations` en, voor Duplicate, `CopyEngine`. Ze werkt op de commandodoelen van `BrowserState`, zodat de sneltoetsen uit `MainMenu` dezelfde code gebruiken, en zet menu-items aan of uit op basis van `MenuModel` (KTD20).
  4. `InputSheets` levert het invoerveld met validatie voor naam, chmod en symlinkpad, en de bevestiging voor de prullenbak.
  5. Rename gebruikt de naamcel die U10 opent; `ItemActions` valideert en voert uit.
- **Execution note:** `MenuModel` test-first; de rest bevestigen in de draaiende app.
- **Test scenarios:**
  - `MenuModel`: een directory geeft precies de dertien acties uit R28 in die volgorde; het lege vlak dezelfde zonder Rename, Duplicate, Compress en Move to Trash; een file de tien acties uit R30.
  - `MenuModel`: een pakket krijgt het file-menu plus Show Package Contents; een item direct in `/Volumes` krijgt Eject erbij; bij twee geselecteerde items zijn alleen Copy path, Compress, Chmod en Move to Trash ingeschakeld.
  - Covers AE7. In de app: Move to Trash op een file gooit hem direct weg; op een map komt eerst de bevestiging; Cmd+Backspace doet hetzelfde.
  - Move to Trash op een file op een disk image zonder prullenbak vraagt of het definitief weg mag en noemt het volume.
  - Met twee items geselecteerd zijn Cmd+D en F2 uitgeschakeld in het hoofdmenu, net als in het rechtermuis-menu.
  - Tijdens rename wist Cmd+Backspace tekst in de naamcel en gooit het file niet weg; Cmd+A selecteert de tekst in de cel, niet de rijen.
  - Get info op een symlink toont eigenaar, rechten, volledig pad en het doel.
  - Covers AE8. Create symlink op een map, vul een ander pad in, bevestig: de symlink staat er. Bevestigen met het voorgevulde pad geeft een melding en het veld blijft open.
  - F2 zet de naam in rename-modus met de naam zonder extensie geselecteerd; Enter bevestigt, Escape annuleert; een bestaande naam geeft een melding en blijft in rename-modus.
  - Na rename blijft het item geselecteerd, ook als de sortering het verplaatst.
  - Chmod met `+x` op een script maakt het uitvoerbaar; `999` geeft een melding en verandert niets.
  - Selecteer drie scripts, Chmod `+x`: alle drie zijn uitvoerbaar. Selecteer drie items, Compress: er staat één `Archive.zip` naast.
  - Get directory size toont in een klein paneel een lopende teller en daarna het totaal; het paneel sluiten breekt de telling af.
  - New folder op een directory-rij maakt de map in die directory; op het lege vlak in de getoonde map; een bestaande naam geeft een melding.
  - Copy path en Cmd+Option+C zetten het volledige pad op het klembord; bij twee items twee regels.
  - Open in Terminal opent een WezTerm-venster met die map als werkmap.
  - Duplicate en Cmd+D maken een kopie naast het origineel met de Finder-naam; Compress maakt de zip ernaast.
  - Open in Preview opent het file in Preview; Open with toont de passende apps en opent in de gekozen app.
  - Show Package Contents op een `.app` navigeert het pakket in.
  - Eject op een gekoppelde disk image in `/Volumes` werpt hem uit en de rij verdwijnt.
  - Add to favorites zet de map achteraan in de favorietenbalk van alle windows.
  - Met focus op het filter en een leeg filter doen F2, Cmd+D en Cmd+Backspace niets.
  - Een actie op een item zonder schrijfrechten geeft een melding met de reden.
- **Verification:** `MenuModel`-tests groen; alle scenario's lukken in de gebouwde app.

### U15. Klembord, slepen en voortgang

- **Goal:** Kopiëren, plakken, verplaatsen en slepen, binnen de app en met andere apps, met voortgang en conflictvragen.
- **Requirements:** R27 (slepen naar de balk), R39 tot en met R45, AS14, AS15, AS16, KTD9, KTD10. Covers F2, F3.
- **Dependencies:** U7, U11, U13.
- **Files:** `Sources/Filebrowser/TransferActions.swift`, `Sources/Filebrowser/FileTableView+DragDrop.swift`, `Sources/Filebrowser/OperationCenter.swift`, `Sources/Filebrowser/OperationPanelController.swift`, `Sources/Filebrowser/PathBarView.swift`, `Sources/Filebrowser/FavoritesBarView.swift`.
- **Approach:**
  1. `TransferActions` implementeert Cmd+C, Cmd+V en Cmd+Option+V op de responder chain met file-URL's op het klembord.
  2. `FileTableView+DragDrop` levert rijen als file-URL en valideert drops op een directory-rij of op het lege vlak. `TransferPlanner` bepaalt verplaatsen of kopiëren.
  3. Padonderdelen en favorieten worden dropdoelen. Een map die op de favorietenbalk tussen de knoppen valt wordt een favoriet; op een knop is het een verplaatsing of kopie naar die map.
  4. `OperationCenter` start elke operatie op `CopyEngine`, houdt de lopende operaties bij en toont na 1 seconde het paneel. Het paneel toont voortgang, een annuleerknop, de conflictvraag en aan het eind het overzicht van mislukte items.
- **Test scenarios:** In de draaiende app.
  - Covers F3. Selecteer een file, Cmd+C, navigeer naar een andere map, Cmd+Option+V: het file staat daar en is uit de bron weg; Cmd+[ gaat terug naar de bron.
  - Covers F2. Cmd+N, navigeer in het tweede window naar een doelmap op hetzelfde volume, sleep een file uit het eerste: het is verplaatst.
  - Cmd+C in Finder, Cmd+V in de app, en andersom: het file wordt gekopieerd.
  - Cmd+V in de bronmap maakt een `copy`.
  - Sleep naar een directory-rij, naar een padonderdeel en naar een favoriet: het item komt in die map; het doel licht op tijdens het slepen.
  - Sleep met Option ingedrukt binnen hetzelfde volume: het item wordt gekopieerd.
  - Sleep naar een gekoppelde disk image: het item wordt gekopieerd en de bron blijft staan.
  - Sleep een file naar het bureaublad van Finder en een file uit Finder naar de lijst: beide werken.
  - Sleep een map naar een lege plek op de favorietenbalk: hij wordt een favoriet en wordt niet verplaatst.
  - Sleep een map op zichzelf of in een eigen submap: het doel licht niet op en er gebeurt niets.
  - Sleep drie geselecteerde items tegelijk: alle drie komen aan.
  - Plak een file waar al een file met die naam staat: de vraag verschijnt; Replace, Skip en Keep Both doen wat ze zeggen; "voor alle" onderdrukt de volgende vraag. Na Replace ligt het oude file in de prullenbak.
  - Een tweede Cmd+Option+V met hetzelfde klembord meldt dat de bron weg is en verandert niets.
  - Kopieer een map van enkele GB naar een disk image: na een seconde verschijnt het paneel met voortgang; het window blijft navigeerbaar; Annuleren stopt en ruimt het halve item op.
  - Sluit het bronwindow tijdens de kopie: de operatie loopt door en het paneel blijft staan.
  - Plak met tekst op het klembord: er gebeurt niets.
  - Plak in een map zonder schrijfrechten: het overzicht noemt de mislukte items.
- **Verification:** Alle scenario's lukken; de kerntests blijven groen.

### U16. Sneltoets, instellingen en `open -a`

- **Goal:** De app van buitenaf oproepen: met de systeembrede sneltoets en met `open -a`.
- **Requirements:** R48, R49, AS6, AS16 (afsluiten tijdens een operatie), KTD12, KTD13.
- **Dependencies:** U15.
- **Files:** `Sources/Filebrowser/GlobalHotkey.swift`, `Sources/Filebrowser/SettingsWindowController.swift`, `Sources/Filebrowser/AppDelegate.swift`.
- **Approach:** `GlobalHotkey` registreert de combinatie uit `SettingsStore`, registreert opnieuw bij een wijziging en haalt de app naar voren volgens KTD12. Het instellingenvenster heeft één opnameveld dat combinaties zonder Cmd of Ctrl weigert. `AppDelegate` handelt `application(_:open:)` af volgens KTD13 en vraagt bij afsluiten tijdens een lopende operatie wat er moet gebeuren.
- **Execution note:** Bouw en test eerst het naar voren halen met een vaste combinatie, vóór het instellingenvenster. Werkt het heropenen van de eigen bundel niet na een echte toetsdruk, stop en meld het.
- **Test scenarios:** In de lokaal gebouwde app.
  - Met een andere app actief en op de voorgrond: Ctrl+Option+Cmd+F haalt Filebrowser naar voren met het laatst gebruikte window bovenop; zonder open window opent er een nieuw window in home.
  - De sneltoets met Filebrowser al vooraan opent geen extra window.
  - Stel in het instellingenvenster een andere combinatie in: de nieuwe werkt direct, de oude niet meer, en na opnieuw starten nog steeds.
  - Het opnameveld weigert Option+F en toont waarom.
  - Een combinatie die macOS al gebruikt geeft een melding dat registreren mislukte en laat de oude staan.
  - `open -a` op de gebouwde bundel met `~/proj` als argument, met de app open, opent een nieuw window op `proj`.
  - Hetzelfde met de app gesloten start de app met precies één window, op `proj`.
  - Starten zonder argument opent één window op home.
  - Na een build opent een dubbelklik op een map in Finder nog steeds Finder, en Filebrowser staat niet in "Open met" voor mappen.
  - Cmd+Q tijdens een lopende kopie vraagt om annuleren en afsluiten of doorgaan. Na annuleren en afsluiten sluit de app pas als het tijdelijke item is opgeruimd.
- **Verification:** Alle scenario's lukken; er verschijnt geen vraag om Accessibility-toestemming.

### U17. Installeren, documentatie en acceptatie

- **Goal:** De app staat in `/Applications`, de architectuur is beschreven en elk Acceptance Example is nagelopen.
- **Requirements:** R51, alle AE's en F's; KTD6, KTD19.
- **Dependencies:** U14, U16, U18.
- **Files:** `publish.sh`, `scripts/fb`, `docs/architecture.md`, `docs/acceptance.md`.
- **Approach:**
  1. `publish.sh` controleert de signing-identiteit, draait de tests, hoogt daarna `VERSION` op, bouwt release, sluit een draaiende versie, verplaatst de oude bundel naar de prullenbak, zet de nieuwe in `/Applications/Filebrowser.app` en kopieert `scripts/fb` naar `~/.local/bin/fb`. Een lege `VERSION` of een falende test stopt het script.
  2. `docs/architecture.md` beschrijft de twee targets, de gegevensstroom van toets tot effect en de punten waar AppKit en de kern elkaar raken.
  3. `docs/acceptance.md` is de checklist met AE1 tot en met AE13, F1 tot en met F3 en de eenmalige stap Full Disk Access, met per regel de uitkomst van de laatste run.
- **Execution note:** Vooral packaging en controle; bewijs is de ingevulde checklist.
- **Test scenarios:**
  - `./publish.sh` zet een gesigneerde bundel in `/Applications` met het opgehoogde versienummer in Over Filebrowser.
  - In een shell in `~/proj`: `fb` opent een window op `~/proj`; `fb ~/Downloads` en `fb ..` openen die mappen; `fb` met een pad dat niet bestaat geeft een foutmelding in de shell en opent geen window.
  - `fb` met de app gesloten start de app met één window op de huidige directory, zonder extra window in home.
  - Een pad met een spatie werkt: `fb "mijn map"`.
  - Met een tweede bundel in `.build/Filebrowser.app` start `fb` de versie uit `/Applications`.
  - `./publish.sh` met een falende test installeert niets en laat `VERSION` ongewijzigd.
  - Na Full Disk Access tonen Desktop, Documents, Downloads en een extern volume hun inhoud zonder toestemmingsvraag.
  - Na een tweede `./publish.sh` is Full Disk Access er nog.
  - Elke AE en F in `docs/acceptance.md` is in de geïnstalleerde app nagelopen en afgevinkt.
- **Verification:** De checklist is volledig groen in de geïnstalleerde app.

### U18. App-icoon in `.icon`-formaat

- **Goal:** Het icoon krijgt in Dock en Finder het glas-uiterlijk van macOS 26+.
- **Requirements:** R5, KTD18.
- **Dependencies:** U1.
- **Files:** `assets/AppIcon.icon/`, `scripts/build_app.sh`.
- **Approach:**
  1. Maak `assets/AppIcon.icon` volgens KTD18. De laag komt uit `assets/icon.svg` zonder het achtergrondvlak; `assets/icon.png` is ongeschikt omdat de achtergrond erin gebakken zit.
  2. Het buildscript compileert de map met `actool` naar een tijdelijke map, kopieert alleen `Assets.car` naar de bundel en zet `CFBundleIconName` in de `Info.plist` van de bundel. `CFBundleIconFile` blijft wijzen naar de handgemaakte `.icns`.
  3. Geeft `actool` een fout, dan bouwt het script door zonder `Assets.car` en zonder `CFBundleIconName`, met een waarschuwing.
- **Test scenarios:**
  - `ictool` rendert `assets/AppIcon.icon` naar een PNG waarop voorgrond en achtergrond kloppen.
  - De gebouwde bundel bevat `Assets.car` en de handgemaakte `.icns` van 229 KB, niet de kleinere van `actool`.
  - Het icoon in de Dock heeft geen door het systeem getekend plaatje eromheen en volgt licht en donker.
  - Met een kapotte `icon.json` bouwt het script door, toont de app het `.icns`-icoon en staat er een waarschuwing in de uitvoer.
- **Verification:** Het icoon ziet er in de Dock naast Finder en Safari uit als een native icoon.

---

## Verification Contract

| Poort | Commando | Wanneer |
|---|---|---|
| Bouwen | `swift build` | Na elke unit; geen fouten en geen concurrency-waarschuwingen |
| Kerntests | `swift test` | Na elke unit; alle tests groen |
| Budgetten | `swift test -c release` | Na U2, U3 en U5; de benchmarks blijven binnen KTD21 |
| Lokale app | `./runlocal.sh` | Na elke UI-unit (U10 tot en met U16 en U19); de scenario's van die unit nalopen in de gebouwde bundel |
| Signing | `codesign -dv .build/Filebrowser.app` | Na U1 en in U17; identiteit en bundle-ID ongewijzigd |
| Installatie | `./publish.sh` | In U17 |
| Acceptatie | `docs/acceptance.md` nalopen | In U17, in de geïnstalleerde app |

UI-scenario's draaien altijd tegen de bundel, nooit tegen de kale executable uit `.build`: zonder `Info.plist` werken `open -a`, het icoon en de TCC-teksten niet.

---

## Definition of Done

- Elke R uit de Product Contract werkt in de geïnstalleerde app, of staat met een trigger onder Deferred to Follow-Up Work.
- AE1 tot en met AE13 en F1 tot en met F3 zijn afgevinkt in `docs/acceptance.md`.
- `swift build` en `swift test` zijn groen op de eindstand.
- Elke rij van het Keyboard contract die `BrowserState` beslist heeft een test in `BrowserStateTests`; Tab, Cmd+V, Cmd+Option+V, Cmd+L en Cmd+N zijn in de app nagelopen onder U10, U11, U15 en U19.
- Geen enkel testscenario van U7 laat een tijdelijk item achter of wijzigt een bestaand item zonder Replace.
- Geen logica in de app-target die zonder UI te testen was; die hoort in `FilebrowserCore`.
- Mislukte pogingen en experimentele code zijn uit de diff verwijderd, inclusief ongebruikte stubs.
- `docs/architecture.md` beschrijft de eindstand.
- Per unit: de test scenarios van die unit zijn uitgevoerd en de Verification-regel klopt.
