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

`publish.sh` installeert: identiteit en `VERSION` controleren, `swift test`, dan pas `VERSION` ophogen, release bouwen, de draaiende versie uit `/Applications` sluiten, de oude bundel naar de prullenbak, de nieuwe op zijn plek, registreren bij LaunchServices en `scripts/fb` naar `~/.local/bin/fb`. Een falende test stopt vóór er iets verandert; een fout daarna zet `VERSION` terug. `fb` is `open -b nl.harmsen.filebrowser` met het pad of de huidige map, zodat een bundel in `.build` nooit per ongeluk start.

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
| `FileViewerRequest` | Zet de URL's van `application(_:open:)` om naar windows: een map opent zichzelf, een file of pakket opent zijn map met het item geselecteerd, één window per map. `Kind(of:)` leest wat er op een pad staat (symlink naar een map telt als map, een pakket als item) en wordt ook door de favorietenbalk gebruikt. |
| `FileViewerSetting` | Leest en schrijft de globale default `NSFileViewer` met CFPreferences; uitzetten laat de waarde van een andere app staan. |

## Schil

| Bestand | Verantwoordelijkheid |
|---|---|
| `AppDelegate` | Levenscyclus, alle windows, `SettingsStore`, `GlobalHotkey` en `OperationCenter`. `application(_:open:)` krijgt `open -a`, `fb` en Show in Finder (via `NSFileViewer`) binnen, bij een koude start vóór `applicationDidFinishLaunching`, en opent de windows die `FileViewerRequest` bepaalt. Afsluiten tijdens een operatie vraagt eerst. |
| `MainMenu` | Het hoofdmenu in code, met de standaardselectors voor kopiëren, plakken en alles selecteren. |
| `BrowserWindowController` | Eén window: voert invoer naar `BrowserState`, voert effecten uit, rendert, lijst en kijkt mee. Biedt `ItemActions` en `TransferActions` aan als extra doelen in de responder chain. |
| `FileTableView` (+`Keyboard`, +`DragDrop`) | De lijst: de toetsroute via de tekstinvoer van AppKit, rijen slepen als file-URL en drops op een directory-rij of het lege vlak. |
| `PathBarView` | Padonderdelen als kleine knoppen met losse `/`-labels ertussen en het filter erachter; een klik op een `/` of de lege balk maakt het pad bewerkbaar. Elk onderdeel is een dropdoel. |
| `FavoritesBarView` | Favorietenknoppen; een drop op een knop verplaatst of kopieert erheen, een map tussen de knoppen wordt favoriet. |
| `PreviewPaneController`, `MetadataView`, `InfoPanelController` | Preview pane, Quick Look en Get info. |
| `ContextMenuBuilder`, `ItemActions`, `InputSheets` | Rechtermuis-menu uit `MenuModel` en de item-acties met hun invoervelden. |
| `TransferActions` | Cmd+C, Cmd+V en Cmd+Option+V met file-URL's op het klembord, en de droplogica voor lijst, padbalk en favorietenbalk (`TransferPlanner` beslist). |
| `OperationCenter`, `OperationPanelController` | Elke kopie of verplaatsing loopt op `CopyEngine` onder de app, niet onder een window. Het paneel verschijnt na 1 seconde of direct bij een vraag, toont per operatie voortgang en Annuleren, de conflictvraag en aan het eind de mislukte items. |
| `GlobalHotkey` | Systeembrede sneltoets met Carbon `RegisterEventHotKey`, zonder Accessibility. Een toetsdruk heropent de eigen bundel via `NSWorkspace`. Weigert combinaties die macOS zelf gebruikt (`CopySymbolicHotKeys`). |
| `SettingsWindowController` | Opnameveld voor de sneltoets (zonder Cmd of Ctrl geweigerd met de reden) en de schakelaar "Use Filebrowser for Show in Finder", die bij elk openen `NSFileViewer` leest. |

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
| File-operaties | Menu-acties naar `FileOperations`; Duplicate direct naar `CopyEngine` |
| Klembord en slepen | `TransferActions` vraagt `TransferPlanner` om het dropdoel te beoordelen en start de operatie bij `OperationCenter` |
| Operaties | `OperationCenter` draait `CopyEngine`; voortgang via een `Mutex` die het paneel elke 0,1 s leest, conflictvragen als async callback naar het paneel. Windows zien de uitkomst via hun watcher. |
| Sneltoets | `GlobalHotkey` leest en schrijft `SettingsStore.hotkey`, alleen na een gelukte registratie |

## Standaard bestandsweergave

De schakelaar in Settings zet de globale default `NSFileViewer` op `nl.harmsen.filebrowser` of haalt hem weg. Daarna sturen apps die starten "Show in Finder" naar Filebrowser. Hieronder de metingen op macOS 27.2.1 met een gesigneerde proefbundel (plan `docs/plans/2026-11-24-002-feature-standaard-bestandsweergave-plan.md`).

**Mappen openen kan niet.** De standaard-handler voor `public.folder` is niet om te zetten. `NSWorkspace.setDefaultApplication(at:toOpenContentType:)` geeft `-50 paramErr`, vanuit een CLI en vanuit de gebundelde app zelf, ook met Finder als doel. `setDefaultApplication(at:toOpenContentTypeOfFileAt:)` met een map geeft `-10815`, en de uitgefaseerde `LSSetDefaultRoleHandlerForContentType` ook `-50`. Dezelfde API werkt wel voor `public.plain-text`. Een bundel in een tijdelijke map (`/private/tmp`) krijgt bovendien de vlag `launch-disabled in-temp-dir` en telt nooit als handler. `open ~/proj` blijft dus bij Finder, en Filebrowser declareert geen documenttype.

**Tonen werkt via `NSFileViewer`.** Staat de globale default `NSFileViewer` op een bundle-ID, dan stuurt `NSWorkspace` "Show in Finder" naar die app:

- Het verzoek is een gewone `odoc` met een bookmark per item en komt binnen via `application(_:open:)`. Alle items zitten in één aanroep.
- Bij een koude start komt het vóór `applicationDidFinishLaunching`, net als `open -a`.
- `activateFileViewerSelectingURLs:`, `open -R`, Dia en VS Code volgen de instelling. Apps lezen de waarde bij hun start: een app die al draait gaat nog naar Finder tot hij herstart.
- Een documenttype is niet nodig.
- Een getoonde map en een met `open -a` geopende map geven exact hetzelfde event; openen en tonen zijn niet te onderscheiden.

**Noodroute.** Start Filebrowser niet terwijl hij de weergave is, dan zet `defaults delete -g NSFileViewer` Finder terug, zonder uitloggen. Apps die al draaien volgen na een herstart.

## Stand

Alle units (U1 tot en met U19) zijn gebouwd. De kern is gedekt door Swift Testing; de schil is alleen in de draaiende app te controleren. De acceptatie staat in `docs/acceptance.md`.
