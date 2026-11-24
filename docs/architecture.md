# Architectuur

Filebrowser is een native macOS-app (macOS 27, Swift 6.4) die Finder vervangt voor dagelijks navigeren. Het plan staat in `docs/plans/2026-11-24-001-feature-filebrowser-plan.md`.

## Indeling

Eén Swift package met twee targets en een testtarget (`Package.swift`):

| Target | Rol | Regels |
|---|---|---|
| `FilebrowserCore` | Alle logica | Geen AppKit, geen `NSWorkspace`. Foundation en CoreServices mogen. Publieke types zijn `Sendable`. Alle I/O buiten de main actor. |
| `Filebrowser` | AppKit-schil | MainActor als standaardisolatie. Alleen weergave en doorgeven van invoer. |
| `FilebrowserCoreTests` | Swift Testing | Eén testbestand per kernbestand. Benchmarks draaien alleen in release. |

SwiftPM kent geen app-product. `scripts/build_app.sh <debug|release>` bouwt de executable, zet `.build/Filebrowser.app` in elkaar en signeert met de Apple Development-identiteit uit de keychain. `runlocal.sh` bouwt debug en opent de bundel.

## Kern

| Bestand | Verantwoordelijkheid |
|---|---|
| `FileItem` | Eén item: naam, zoeknaam (hoofdletter- en accentloos, NFC), soort, datums, grootte. Leest zeven resource keys in één aanroep. |
| `DirectoryLister` | Lijst een map op de achtergrond, afbreekbaar, met getypeerde fouten (`noPermission`, `notFound`, `notADirectory`, `cancelled`). Sorteert in dezelfde taak. |
| `ItemSorter` | `ItemSortOrder` (kolom en richting, Codable) en sorteren met directories altijd boven. |
| `ItemFormatter` | Weergavetekst: naam met `/` of `@`, datum `dd-MM-yyyy HH:mm`, grootte in KB. |
| `ItemFilter` | Zichtbare rijen voor een filtertekst: verborgen namen alleen bij een punt, dan begin van de naam, anders deel van de naam. Vergelijkt alleen zoeknamen. |
| `BrowserState` | De toestandsmachine van één window (zie hieronder). |
| `NavigationHistory` | Terug- en vooruitstapel per window. |
| `PathCompleter` | `~` uitbreiden en Tab-aanvulling tot het langste gedeelde begin. |
| `ChmodParser` | Octale en symbolische chmod-invoer, gelijk aan `/bin/chmod` (BSD `setmode`). |
| `FileOperations` | Map en file maken, exclusief hernoemen, prullenbak, definitief verwijderen, symlink, chmod, comprimeren met `ditto`. |
| `CopyNaming` | Finder-namen voor Duplicate, Keep Both en archieven. |
| `DirectorySizer` | Totale grootte van een map, met tussenstanden en afbreekbaar. |
| `TransferPlanner` | Beslist per item kopiëren, verplaatsen, overslaan of weigeren, op volume en file-ID. |
| `CopyEngine` | Kopiëren en verplaatsen met `copyfile(3)`, altijd via een tijdelijke naam en een exclusieve rename. Conflictvraag, voortgang en annuleren. |
| `DirectoryWatcher` | FSEvents op de getoonde map, kinderen en kleinkinderen, met hooguit één melding per 0,5 s. |
| `SettingsStore` | Favorieten, sortering per map en sneltoets in `UserDefaults`, met één notificatie per wijziging. Gebonden aan de main actor. |

## Gegevensstroom van toets tot scherm

`BrowserState` is een waardetype met één ingang: `handle(Input) -> [Effect]`.

1. De schil vertaalt een toets, klik of menucommando naar een `Input` (`key`, `command`, `userSelected`, `sortBy`, `navigate`, `refresh`, `itemsArrived`, `listingFailed`).
2. `BrowserState` past filter, focus (filter, lijst of laden), selectie en geschiedenis aan en geeft effecten terug: `list`, `open`, `quickLook`, `startRename`, `perform`, `scrollTo`, `message`, `cancelListing`, `saveSortOrder`.
3. De schil voert de effecten uit. Bij `list` roept ze `DirectoryLister` aan en levert de uitkomst terug als `itemsArrived` of `listingFailed`, met het volgnummer zodat een verouderd antwoord vervalt.
4. De schil leest `visibleRows`, `selection`, `previewTarget` en `emptyText` en schrijft die naar de tabel.

Sorteren gebeurt nooit in `BrowserState`: een klik op een kolomkop geeft `saveSortOrder` en een herlijsting met de nieuwe volgorde. Een herlijsting door FSEvents of sorteren zet de toestand niet op laden en behoudt filter, focus en selectie. Tijdens het laden van een nieuwe map staan toetsen in een wachtrij van hooguit 64, die wordt afgespeeld zodra de items binnen zijn.

## Waar AppKit en de kern elkaar raken

| Raakvlak | Richting |
|---|---|
| Toetsen en commando's | Schil naar `BrowserState.handle` |
| Lijsten | Effect `list` naar `DirectoryLister`, uitkomst terug als invoer |
| Mapwijzigingen | `DirectoryWatcher`-melding wordt `refresh`, of navigeren naar de ouder bij `gone` |
| Instellingen | `SettingsStore`-notificaties naar alle windows |
| File-operaties | Menu-acties naar `FileOperations` en `CopyEngine` |

## Stand

De kern (U1 tot en met U9) en het icoon (U18) zijn gebouwd en getest. De app-schil is nog een leeg window met alleen een Quit-menu. Window, lijst, toetsroute, padbalk, preview, favorieten, menu's, slepen, sneltoets en installatie (U10 tot en met U17) volgen.
