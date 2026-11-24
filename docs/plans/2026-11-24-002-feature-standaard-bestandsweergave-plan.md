---
title: Standaard bestandsweergave - Plan
type: feat
date: 2026-11-24
topic: standaard-bestandsweergave
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-plan-bootstrap
execution: code
---

# Standaard bestandsweergave - Plan

## Goal Capsule

- **Objective:** Mappen die HP vanuit Terminal of een andere app opent, en bestanden die een andere app "in Finder toont", komen in Filebrowser terecht in plaats van in Finder. HP zet dat met één handeling aan en net zo makkelijk weer terug naar Finder.
- **Means:** Filebrowser declareert `public.folder` en wordt via `NSWorkspace` standaard-handler voor mappen (KTD1, KTD2). Tonen loopt via de globale default `NSFileViewer`, alleen als de spike in U1 slaagt (KTD3). Eén schakelaar in Settings zet beide aan en uit (KTD6).
- **Authority:** Bij productgedrag winnen de R-IDs, daarna de Assumptions (AS-IDs). Bij techniek winnen de KTD's van dit plan. Waar dit plan iets zegt over mappen openen, gaat het boven KTD13 en het U16-checkpunt "Filebrowser staat niet in Open met voor mappen" uit `docs/plans/2026-11-24-001-feature-filebrowser-plan.md`. De rest van plan 001 blijft gelden, ook de koude-startregel uit KTD13.
- **Execution profile:** Bestaande app. Eerst een spike buiten de repo, dan kernlogica test-first in `FilebrowserCore`, dan de schil met een checklist die HP naloopt, want agents zien de UI niet en hebben geen Accessibility- of schermopnamerechten.
- **Stop conditions:**
  - Faalt de spike (U1) voor tonen, dan vervallen R4 tot en met R6, AE3, AE4, U4, het tonen-deel van AE5 en het `NSFileViewer`-deel van U2, U5 en U6. Deel 1 en de schakelaar voor mappen gaan door; R7 en R8 gelden dan alleen voor mappen openen.
  - Blijkt in U1 dat `setDefaultApplication(at:toOpenContentType:)` voor `public.folder` niet werkt of niet terug te draaien is naar Finder, stop dan en meld het: dan vervalt het hele plan behalve de documentatie van de bevinding.
  - Laat terugzetten naar Finder in U1 of U6 een toestand achter die alleen uitloggen of herstarten herstelt, stop en meld het voordat de schakelaar wordt opgeleverd.
- **Finishes and ships:** De uitvoerder levert U1 tot en met U7. HP loopt de checklist in `docs/acceptance.md` na in de geïnstalleerde app en installeert zelf met `./publish.sh`.

---

## Product Contract

### Summary

Filebrowser wordt op verzoek de standaardweergave voor mappen en voor "Toon in Finder" vanuit andere apps. Een schakelaar in Settings zet het aan en zet Finder terug. Zonder die schakelaar verandert er niets aan het huidige gedrag.

### Problem Frame

Filebrowser vervangt Finder voor dagelijks navigeren (`docs/doel.md`), maar alles wat buiten de app begint gaat nog naar Finder: `open .` in Terminal, een map die een andere app opent, en "Show in Finder" in Xcode, VS Code of de downloadlijst van een browser. HP belandt dan alsnog in Finder en moet de map in Filebrowser opnieuw opzoeken.

### Key Decisions

- **Tonen vanuit andere apps alleen na een geslaagde spike.** (session-settled: user-directed, gekozen boven direct bouwen: hoe een verzoek via `NSFileViewer` binnenkomt is niet gedocumenteerd.) Governs R4, R5, R6.
- **Aan- en uitzetten is omkeerbaar, inclusief terug naar Finder.** (session-settled: user-directed, gekozen boven een eenmalige installatiestap.) Governs R7, R8, R9, R10.

### Requirements

**Mappen openen**

- R1. Met de schakelaar aan opent een map die via LaunchServices wordt geopend, zoals `open ~/proj`, `open .` of een map die een andere app opent, een nieuw Filebrowser-window op die map.
- R2. Met de schakelaar uit openen mappen in Finder zoals nu; Filebrowser wordt nooit vanzelf gekozen.
- R3. Start de app door een map-verzoek, dan staat er precies één window, op die map.

**Tonen vanuit andere apps**

- R4. Met de schakelaar aan opent een "Show in Finder" vanuit een app die de systeemweergave volgt Filebrowser vooraan, met de map van het item open en het item geselecteerd.
- R5. Start de app door een toon-verzoek, dan staat er precies één window per getoonde map en geen extra window in home.
- R6. Een verzoek met items in verschillende mappen geeft één window per map.

**Aan en uit**

- R7. Eén schakelaar in Settings zet mappen openen en tonen samen aan of uit. Bij het openen van Settings toont de schakelaar de werkelijke toestand van het systeem.
- R8. Uitzetten maakt Finder weer de standaard voor mappen en voor tonen.
- R9. Mislukt aan- of uitzetten, of weigert HP een vraag van macOS, dan blijft de oude toestand staan en zegt Settings waarom.
- R10. `docs/architecture.md` beschrijft hoe Finder terugkomt zonder dat Filebrowser start.
- R11. Na een nieuwe installatie met `./publish.sh` staat de schakelaar nog zoals hij stond en wijzen mappen en tonen naar de bundel in `/Applications`.

### Acceptance Examples

- AE1. **Covers R1, R3.** Schakelaar aan, Filebrowser gesloten: `open ~/proj` in Terminal start Filebrowser met één window op `~/proj`. Met Filebrowser open komt er een tweede window op `~/proj` bij.
- AE2. **Covers R2.** Schakelaar uit: `open ~/proj` opent een Finder-window op `proj`.
- AE3. **Covers R4.** Schakelaar aan: "Show in Finder" op `~/Downloads/rapport.pdf` vanuit een app die de systeemweergave volgt opent een window op `~/Downloads` met `rapport.pdf` geselecteerd en in beeld.
- AE4. **Covers R6.** Een toon-verzoek voor `~/proj/a.txt`, `~/proj/b.txt` en `~/Downloads/c.pdf` geeft twee windows: `~/proj` met `a.txt` geselecteerd en `~/Downloads` met `c.pdf` geselecteerd.
- AE5. **Covers R8.** Schakelaar uit: `open ~/proj` en "Show in Finder" vanuit een net gestarte app komen weer in Finder uit.

### Scope Boundaries

- Bureaublad, Dock-icoon en Dock-stapels, Cmd+Option+Space, en de open- en bewaarvensters van macOS blijven bij Finder.
- Apps die Finder hard aanspreken via AppleScript of bundle-ID blijven bij Finder; Filebrowser vangt die niet af.
- Een dubbelklik op een map binnen Finder blijft in Finder.

#### Deferred to Follow-Up Work

- Een toon-verzoek voor een verborgen item (naam met een punt) selecteert het item: nu opent de map zonder selectie, omdat `BrowserState` alleen zichtbare rijen selecteert. Trigger: HP toont een verborgen file vanuit een andere app en mist de selectie.
- Meerdere items in één map allemaal selecteren: nu wordt alleen het eerste geselecteerd (AS2). Trigger: HP toont regelmatig meerdere items tegelijk en mist de rest.
- Een bestaand window op dezelfde map hergebruiken in plaats van een nieuw window (AS1). Trigger: HP sluit na tonen geregeld dubbele windows.

### Outstanding Questions

Geen ervan blokkeert de start. Tot HP anders beslist geldt de genoemde standaard.

- Q1. Eén schakelaar voor mappen en tonen samen, of twee aparte? Standaard: één (R7). Twee is pas zinvol als HP mappen wel en tonen niet wil, of andersom.
- Q2. Elk verzoek een nieuw window, of een bestaand window op dezelfde map naar voren halen? Standaard: nieuw window (AS1).
- Q3. Alleen een schakelaar in Settings, of ook een script (optie C uit KTD6)? Standaard: alleen de schakelaar plus de noodroute.
- Q4. Akkoord dat de debug-bundel geen documenttype heeft (KTD5), zodat de map-handler alleen met de geïnstalleerde app te testen is? Standaard: ja.
- Q5. Stap 5 van U1 vraagt HP om in minstens twee echte apps "Show in Finder" te kiezen terwijl de proefbundel standaard is. Wanneer past dat?

### Dependencies / Assumptions

- Zelfde machine en toolchain als plan 001: macOS 27, Swift 6.4, de Apple Development-identiteit uit de keychain.
- U3, U4 en U6 schrijven `Sources/Filebrowser/AppDelegate.swift`, `BrowserWindowController.swift` en `SettingsWindowController.swift`. Daar loopt nu ander werk in de working tree; deze units beginnen pas als dat is vastgelegd.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **`public.folder` als Viewer met `LSHandlerRank` `Alternate`.** `Resources/Info.plist` krijgt één `CFBundleDocumentTypes`-entry voor `public.folder`, rol Viewer. Reden voor `Alternate`: de declaratie alleen maakt Filebrowser nooit standaard; dat gebeurt alleen via de schakelaar (R2). Pakketten zoals `.app` vallen onder `com.apple.package` en niet onder `public.folder`, dus blijven ze bij hun eigen app. Volumes vallen er wel onder en openen dus ook in Filebrowser. De koude-startregel uit KTD13 van plan 001 blijft: `application(_:open:)` komt vóór `applicationDidFinishLaunching` en het home-window opent alleen als er dan nog geen window is.
- KTD2. **Standaard maken met `NSWorkspace.setDefaultApplication(at:toOpenContentType:)`.** Aan: de URL van de eigen bundel met `UTType.folder`. Uit: dezelfde aanroep met `/System/Library/CoreServices/Finder.app`. De SDK markeert `LSSetDefaultRoleHandlerForContentType` als uitgefaseerd met deze methode als vervanger. De header zegt dat sommige types een asynchrone vraag aan de gebruiker geven vóór de completion handler; U1 stelt vast of dat voor `public.folder` zo is. Het `LSHandlers`-plist met de hand bewerken valt af: niet ondersteund, en gebruikers melden dat het pas na een herstart werkt en dat terugzetten soms faalt. De aanroep zit in de app-target, omdat de kern geen `NSWorkspace` mag gebruiken (KTD2 van plan 001).
- KTD3. **Tonen via de globale default `NSFileViewer` met de eigen bundle-ID.** Schrijven gebeurt met CFPreferences in het domein voor alle apps van de huidige gebruiker; uitzetten verwijdert de sleutel en schrijft nooit `com.apple.finder`. Staat er de bundle-ID van een andere app, dan laat uitzetten die staan. Hoe het verzoek binnenkomt (welk Apple Event, of via `application(_:open:)`) en in welke volgorde bij een koude start, legt U1 vast; de handler wordt geïnstalleerd in `applicationWillFinishLaunching`, zodat een verzoek dat de app start niet verloren gaat. Apps lezen `NSFileViewer` bij hun start, dus een app die al draait volgt de wijziging pas na een herstart (te bevestigen in U1).
- KTD4. **Van verzoek naar windows is kernlogica.** `FilebrowserCore` krijgt een pure functie die een lijst URL's plus de soort verzoek (openen of tonen) omzet naar een lijst windows, elk met een map en hooguit één te selecteren naam. Het uitlezen van een `NSAppleEventDescriptor` naar URL's zit ook in de kern, want die klasse hoort bij Foundation. Of een pad een map is, krijgt de functie als ingespoten opzoeking, zodat de tests geen bestanden nodig hebben. De schil roept per window de bestaande invoer `navigate(_:select:)` van `BrowserState` aan; `BrowserState` zelf verandert niet.
- KTD5. **Alleen de geïnstalleerde bundel claimt mappen.** `scripts/build_app.sh` haalt `CFBundleDocumentTypes` uit de `Info.plist` van een debug-bundel. `publish.sh` meldt de oude bundel af bij LaunchServices voordat die naar de prullenbak gaat. Reden: LaunchServices kent nu al Filebrowser-bundels met dezelfde bundle-ID in `.build`, in `.worktrees/*/.build` en in `~/.Trash`; met een documenttype erin kan een van die kopieën het map-verzoek krijgen.
- KTD6. **Eén schakelaar in Settings, plus een noodroute zonder app in de documentatie.** De afweging:

| Optie | Voor | Tegen |
|---|---|---|
| A. Schakelaar in Settings | Toont de echte toestand, hergebruikt het bestaande venster, één plek voor aan en uit | Om terug te zetten moet Filebrowser starten |
| B. Script `scripts/default-viewer on\|off` | Werkt ook als de app niet start | Er is geen shellcommando voor de map-handler: het script moet het `LSHandlers`-plist bewerken (zie KTD2) of Swift-code uitvoeren, en dupliceert de logica van A |
| C. A en B samen | Beide voordelen | Twee implementaties van dezelfde omschakeling die uit elkaar kunnen lopen |

  Gekozen: A. Het nadeel van A vangt de noodroute op: `defaults delete -g NSFileViewer` en `lsregister -u` op elk pad dat `lsregister -dump` voor `nl.harmsen.filebrowser` toont, waarna LaunchServices voor mappen terugvalt op Finder. Alleen weggooien is geen noodroute, want een bundel in de prullenbak blijft geregistreerd. U1 bevestigt dat de terugval werkt, ook met meerdere kopieën onder dezelfde bundle-ID.

- KTD7. **Naar voren komen na tonen.** Een map-verzoek via LaunchServices activeert de app zelf. Komt Filebrowser na een toon-verzoek niet vooraan, dan gebruikt de schil hetzelfde heropenen van de eigen bundel als de sneltoets (KTD12 van plan 001), als gedeelde functie en niet als kopie uit `GlobalHotkey`.

### Assumptions

- AS1. Elk verzoek opent een nieuw window, ook als er al een window op die map staat, net als `open -a` (AS6 van plan 001).
- AS2. Meerdere items in één map geven één window waarin het eerste item uit het verzoek geselecteerd is.
- AS3. Een map tonen opent de bovenliggende map met de map geselecteerd. Een map openen opent de map zelf. `/` tonen opent `/` zonder selectie.
- AS4. Een file openen via `application(_:open:)`, zoals `open -a Filebrowser notes.md`, opent voortaan de map met de file geselecteerd; nu gebeurt dat zonder selectie.
- AS5. Een pad dat niet bestaat valt uit het verzoek. Blijft er niets over bij een koude start, dan opent het gewone home-window.
- AS6. Een symlink naar een map wordt bij openen behandeld als map en geopend op het logische pad (AS8 van plan 001).
- AS7. De schakelaar staat standaard uit. `./publish.sh` zet hem niet aan of uit.
- AS8. Staat maar één van beide op Filebrowser, dan toont de schakelaar "aan" met een regel die zegt welk deel ontbreekt. Uitzetten zet dan beide uit; wie beide aan wil, zet uit en weer aan.
- AS9. De teksten in Settings zijn Engels, net als de rest van de app.

### High-Level Technical Design

Twee routes komen samen bij dezelfde kernfunctie.

```mermaid
flowchart TB
  T["open ~/proj of een andere app opent een map"] --> LS[LaunchServices: standaard voor public.folder]
  R["Show in Finder in een andere app"] --> NW["NSWorkspace in die app leest NSFileViewer"]
  LS -->|"odoc"| AO["AppDelegate.application(_:open:)"]
  NW -->|"event uit U1"| AE["AE-handler, geïnstalleerd in applicationWillFinishLaunching"]
  AE --> P["Kern: descriptor naar URL's"]
  AO --> Q["Kern: URL's plus soort verzoek naar windows"]
  P --> Q
  Q --> W["Per window: openWindow(at:select:)"]
  W --> B["BrowserState.navigate(map, select: naam)"]
```

Toestand van de schakelaar, gelezen bij het openen van Settings:

| Map-handler | `NSFileViewer` | Schakelaar | Extra regel |
|---|---|---|---|
| Filebrowser | eigen bundle-ID | aan | geen |
| Finder of andere app | ontbreekt of andere app | uit | geen |
| Filebrowser | ontbreekt of andere app | aan | "Show in Finder still goes to the previous viewer." |
| Finder of andere app | eigen bundle-ID | aan | "Folders still open in Finder." |

Faalt de spike voor tonen, dan telt alleen de map-handler en vallen de twee onderste rijen weg.

### Risks

| Risico | Gevolg | Maatregel |
|---|---|---|
| `NSFileViewer` wordt op macOS 27 niet meer gevolgd, of alleen door een paar apps | R4 werkt niet of nauwelijks | U1 test met minstens twee echte apps; faalt het, dan vervalt deel 2 (Stop conditions) |
| Terugzetten naar Finder werkt pas na uitloggen; gebruikers meldden dat bij het bewerken van `LSHandlers` | HP zit vast aan Filebrowser | U1 test terugzetten via de API en de noodroute; KTD2 bewerkt het plist niet |
| `setDefaultApplication` vraagt voor `public.folder` om bevestiging | Een agent kan de vraag niet zien of beantwoorden | De vraag hoort bij de checklist van HP; de schakelaar wacht op de completion handler (R9) |
| LaunchServices kiest een `.build`- of prullenbakkopie als handler | Mappen openen een oude of debug-versie | KTD5; U7 controleert met `ps` welk pad draait na `open ~/proj` |
| Een toon-verzoek bij een koude start komt na `applicationDidFinishLaunching` binnen | Een extra window in home naast het getoonde | U1 meet de volgorde; U4 heeft een scenario voor exact één window (R5) |
| Filebrowser start niet meer terwijl hij standaard is | Mappen openen niets | Noodroute uit KTD6, beschreven in `docs/architecture.md` (R10) |
| Apps die al draaien houden de oude `NSFileViewer` | Tonen gaat na omzetten nog even naar de vorige weergave | Settings meldt dat het geldt voor apps die daarna starten, als U1 dit bevestigt |

### Sources & Research

- SDK-controle op deze machine: `NSWorkspace.h` heeft `setDefaultApplicationAtURL:toOpenContentType:completionHandler:` (macOS 12+) met de opmerking over een asynchrone toestemmingsvraag; `LSInfo.h` markeert `LSSetDefaultRoleHandlerForContentType` als `API_DEPRECATED` met die methode als vervanger. `activateFileViewerSelectingURLs:` en `selectFile:inFileViewerRootedAtPath:` staan er zonder deprecation. `NSAppleEventDescriptor` en `NSAppleEventManager` zitten in Foundation. `AEInstallEventHandler` accepteert `typeWildCard`.
- Huidige toestand op deze machine: `NSFileViewer` is niet gezet; er is geen `LSHandlers`-entry voor `public.folder`. `lsregister -dump` toont Filebrowser-bundels in `/Applications`, `.build`, `.worktrees/checklist/.build` en zeven kopieën in `~/.Trash`.
- ForkLift en Marta zetten `NSFileViewer` globaal met `defaults write -g` plus een `LSHandlers`-entry voor `public.folder` met `LSHandlerRoleAll`; gebruikers melden dat een herstart nodig was en dat terugzetten soms faalde: https://talk.macpowerusers.com/t/forklift-3-default-file-viewer-with-mac-os-catalina-10-15-7/33989, https://www.alfredforum.com/topic/12295-using-marta-or-an-alternative-finder-app-with-alfred/, https://discourse.devontechnologies.com/t/show-in-finder-for-default-app-not-just-apples-finder/17930
- `NSFileViewer` werkt ook per app (`defaults write <app-domein> NSFileViewer <bundle-id>`): https://c-command.com/eaglefiler/help/reveal-in-finder. Handig in U1 om eerst één app om te zetten in plaats van het hele systeem.
- Finder zelf krijgt bij tonen het event `misc`/`mvis`; welk event een andere weergave krijgt is nergens beschreven: https://forum.xojo.com/t/how-do-you-reveal-a-file/74055/3
- `activateFileViewerSelectingURLs:` buiten de main thread crasht op macOS 26.4: https://developer.apple.com/forums/thread/820622. Een proefprogramma in U1 roept het op de main thread aan.
- Bestaande code: `AppDelegate.application(_:open:)` opent per URL een window, een file opent zijn map zonder selectie. `BrowserState.Input.navigate(_:select:)` selecteert en toont een naam zodra de lijst binnen is, alleen onder de zichtbare rijen. `GlobalHotkey.pressed()` heropent de eigen bundel om naar voren te komen.

---

## Implementation Units

| # | Task | Touches | Depends on |
|---|------|---------|------------|
| U1 | Spike: mappen-handler, tonen en terugzetten | proefbundel buiten de repo, `docs/architecture.md` | - |
| U2 | Kern: verzoeken naar windows | `Sources/FilebrowserCore/FileViewerRequest.swift`, `Tests/FilebrowserCoreTests/FileViewerRequestTests.swift` | U1 |
| U3 | Mappen-handler in de bundel | `Resources/Info.plist`, `scripts/build_app.sh`, `publish.sh`, `Sources/Filebrowser/AppDelegate.swift`, `Sources/Filebrowser/BrowserWindowController.swift` | U2 |
| U4 | Tonen vanuit andere apps | `Sources/Filebrowser/AppDelegate.swift`, `Sources/Filebrowser/GlobalHotkey.swift` | U3 |
| U5 | Kern: weergave-instelling en toestand | `Sources/FilebrowserCore/FileViewerSetting.swift`, `Tests/FilebrowserCoreTests/FileViewerSettingTests.swift` | U1 |
| U6 | Schakelaar in Settings | `Sources/Filebrowser/SettingsWindowController.swift`, `Sources/Filebrowser/AppDelegate.swift` | U4, U5 |
| U7 | Documentatie en acceptatie | `docs/architecture.md`, `docs/acceptance.md` | U6 |

U2 en U5 kunnen na U1 naast elkaar, en U5 ook naast U3 en U4. U3, U4 en U6 schrijven alle drie `AppDelegate.swift` en lopen dus na elkaar. Vervalt U4 na de spike, dan hangt U6 rechtstreeks aan U3 en U5.

### U1. Spike: mappen-handler, tonen en terugzetten

- **Goal:** Vaststellen of en hoe Filebrowser standaard kan worden voor mappen en voor tonen op macOS 27, en dat terugzetten naar Finder werkt.
- **Requirements:** R1, R4, R5, R8, R10; KTD1, KTD2, KTD3.
- **Dependencies:** geen.
- **Files:** een proefbundel met een eigen bundle-ID in de scratchpad, niet in de repo; de uitkomst als korte sectie in `docs/architecture.md`.
- **Approach:**
  1. Leg eerst de beginstand vast (`NSFileViewer` afwezig, map-handler Finder) en zet die aan het eind terug, ook als de spike halverwege faalt.
  2. De proefbundel declareert `public.folder` volgens KTD1, is gesigneerd met de Apple Development-identiteit en logt naar een bestand: elk binnenkomend Apple Event (handler op `typeWildCard` voor klasse en ID) met klasse, ID, het type en de inhoud van het directe object, elke aanroep van `application(_:open:)`, en het tijdstip ten opzichte van `applicationWillFinishLaunching` en `applicationDidFinishLaunching`.
  3. Map-handler: zet de proefbundel standaard met de API uit KTD2. Noteer of de completion handler direct terugkomt of pas na een vraag van macOS (komt hij niet binnen tien seconden, dan vraagt HP of er een venster staat). Controleer met `open` op een testmap, warm en koud, wat er binnenkomt. Zet daarna terug naar Finder met dezelfde API en controleer dat `open` weer Finder opent.
  4. Tonen: zet `NSFileViewer` eerst alleen voor een klein proefprogramma, dan globaal. Laat het programma `activateFileViewerSelectingURLs:` op de main thread aanroepen met één file, twee files in één map, en files in twee mappen, warm en koud. Probeer ook `open -R`.
  5. HP-deel: met `NSFileViewer` globaal op de proefbundel kiest HP "Show in Finder" of "Reveal in Finder" in minstens twee echte apps, bijvoorbeeld Xcode, VS Code en de downloadlijst van Safari of Chrome. Noteer per app of het verzoek aankomt en of de app opnieuw moest starten.
  6. Kopieën onder dezelfde bundle-ID: registreer een tweede kopie van de proefbundel op een ander pad, zonder documenttype, en een derde in `~/.Trash`. Noteer welke kopie `open` op de testmap krijgt, ook als de tweede kopie draait. Meld daarna de eerste af en registreer hem opnieuw, zoals `publish.sh` doet, en noteer of de map-handler blijft staan (R11).
  7. Noodroute: met de proefbundel als map-handler, verwijder `NSFileViewer` en meld alle kopieën af met `lsregister -u`; controleer dat `open` en tonen weer bij Finder uitkomen zonder uitloggen.
- **Execution note:** Stopcriterium: verzoeken uit twee echte apps komen bij de proefbundel aan met de juiste file-URL. Lukt dat niet, dan vervalt deel 2 volgens de Stop conditions. Agents kunnen stap 5 niet zelf; plan die met HP.
- **Test scenarios:**
  - Map-handler zetten op de proefbundel: `open` op een testmap komt binnen als `application(_:open:)` met die map, warm en bij koude start.
  - Terugzetten met de API: `open` op de testmap opent Finder.
  - Proefprogramma toont één file: het log toont welk event binnenkomt en met welke descriptor.
  - Twee files in één map en files in twee mappen: het log toont of het één event met een lijst is of meerdere events.
  - Koude start door tonen: het log toont of het event vóór of na `applicationDidFinishLaunching` komt, en of er eerst een `oapp` komt.
  - `open -R` op een file: volgt het `NSFileViewer` of gaat het naar Finder.
  - Twee echte apps leveren een verzoek af bij de proefbundel.
  - Met drie geregistreerde kopieën onder één bundle-ID: het log toont welke kopie het map-verzoek krijgt, en na afmelden en opnieuw registreren staat de map-handler nog.
  - Na de noodroute openen mappen en tonen weer in Finder.
  - Na afloop staat de beginstand terug: `defaults read -g NSFileViewer` geeft een fout en `open` op een map opent Finder.
- **Verification:** De sectie in `docs/architecture.md` noemt: welk event tonen geeft en hoe de descriptor eruitziet, de volgorde bij koude start, of zetten een vraag geeft, welke apps het volgen en of ze moeten herstarten, welke kopie een map-verzoek krijgt bij meerdere kopieën, en of terugzetten en de noodroute werken. Daaruit volgt ga of stop voor deel 2, en of KTD5 volstaat: krijgt een kopie zonder documenttype toch het verzoek, dan meldt de uitvoerder dat vóór U3.

### U2. Kern: verzoeken naar windows

- **Goal:** Eén testbare plek die bepaalt welke windows een open- of toon-verzoek oplevert.
- **Requirements:** R1, R3, R4, R6; AS2, AS3, AS4, AS5, AS6; KTD4.
- **Dependencies:** U1 (de vorm van de descriptor).
- **Files:** `Sources/FilebrowserCore/FileViewerRequest.swift`, `Tests/FilebrowserCoreTests/FileViewerRequestTests.swift`.
- **Approach:**
  1. Een functie neemt de URL's, de soort verzoek en een opzoeking "bestaat, en is het een map" en geeft windows terug in volgorde van eerste voorkomen, gegroepeerd op het gestandaardiseerde pad van de map.
  2. Een tweede functie leest de URL's uit het directe object van een `NSAppleEventDescriptor`, in de vorm die U1 vond. Vervalt deel 2, dan vervalt deze functie.
- **Execution note:** Test-first.
- **Patterns to follow:** `Sources/FilebrowserCore/PathCompleter.swift` en `ItemFilter.swift` voor pure functies met een kleine publieke API; `Tests/FilebrowserCoreTests/PathCompleterTests.swift` voor Swift Testing zonder bestanden.
- **Test scenarios:**
  - Openen van `/Users/hp/proj` (map): één window op `/Users/hp/proj`, geen selectie.
  - Covers AE3. Tonen van `/Users/hp/Downloads/rapport.pdf`: één window op `/Users/hp/Downloads` met `rapport.pdf`.
  - Openen van `/Users/hp/proj/notes.md` (file): window op `/Users/hp/proj` met `notes.md` (AS4).
  - Tonen van de map `/Users/hp/proj`: window op `/Users/hp` met `proj` (AS3).
  - Tonen van `/`: window op `/` zonder selectie.
  - Covers AE4. Tonen van `~/proj/a.txt`, `~/proj/b.txt` en `~/Downloads/c.pdf`: twee windows, `~/proj` met `a.txt` en `~/Downloads` met `c.pdf`, in die volgorde.
  - `/Users/hp/proj/` en `/Users/hp/proj/../proj/a.txt` bij tonen komen in hetzelfde window terecht.
  - Een pad dat niet bestaat valt weg; alleen dat pad gevraagd geeft een lege lijst (AS5).
  - Een lege lijst URL's geeft een lege lijst windows.
  - Openen van een symlink naar een map (opzoeking zegt map): window op het pad van de symlink zelf, niet op het doel (AS6).
  - Descriptor met een lijst van twee file-URL's: twee URL's in dezelfde volgorde.
  - Descriptor met één file-URL zonder lijst: één URL.
  - Descriptor in een ander type dat U1 aantrof, zoals een alias of bookmark: wordt omgezet naar dezelfde URL.
  - Descriptor zonder direct object of met een niet-file-waarde: lege lijst, geen crash.
- **Verification:** `swift test` groen met de nieuwe tests; de kern importeert geen AppKit.

### U3. Mappen-handler in de bundel

- **Goal:** De geïnstalleerde bundel kan standaard-handler voor mappen worden, en een map-verzoek opent het juiste window.
- **Requirements:** R1, R2, R3, R11; KTD1, KTD5.
- **Dependencies:** U2.
- **Files:** `Resources/Info.plist`, `scripts/build_app.sh`, `publish.sh`, `Sources/Filebrowser/AppDelegate.swift`, `Sources/Filebrowser/BrowserWindowController.swift`.
- **Approach:**
  1. `Resources/Info.plist` krijgt de declaratie uit KTD1.
  2. `scripts/build_app.sh debug` verwijdert `CFBundleDocumentTypes` uit de `Info.plist` van de bundel; release laat hem staan (KTD5).
  3. `publish.sh` meldt `/Applications/Filebrowser.app` af bij LaunchServices vlak voordat die naar de prullenbak gaat; registreren van de nieuwe bundel blijft zoals het is.
  4. `BrowserWindowController` krijgt bij het maken een optionele naam om te selecteren en geeft die door aan `navigate(_:select:)`. `AppDelegate.openWindow` geeft hem door.
  5. `AppDelegate.application(_:open:)` laat de kernfunctie uit U2 (soort: openen) de windows bepalen. De koude-startregel blijft (KTD1).
- **Patterns to follow:** de bestaande `application(_:open:)` en de koude-startcontrole in `applicationDidFinishLaunching`; `ItemActions.reveal(_:)` voor `navigate(_:select:)`.
- **Test scenarios:** Agent-controleerbaar. Vóór elk scenario dat de app via de bundle-ID aanspreekt sluit de agent elk Filebrowser-proces, ook dat uit `/Applications`, start de build met `./runlocal.sh` en controleert met `ps` dat alleen `.build/Filebrowser.app` draait:
  - De debug-bundel in `.build` heeft geen `CFBundleDocumentTypes`; een release-bundel wel, met `public.folder`, Viewer en `Alternate`.
  - `publish.sh` met een falende test installeert niets en meldt niets af.
  - `open -b nl.harmsen.filebrowser ~/proj/notes.md` opent een window op `~/proj` met `notes.md` geselecteerd (AS4).
  - Checklist voor HP, in de gebouwde bundel:
  - Covers AE2. Zonder de schakelaar: `open ~/proj` opent Finder, ook na installatie met de declaratie.
  - `fb ~/proj` met de app open en met de app gesloten werkt zoals in U17 van plan 001: één window op `~/proj`, geen extra window in home.
  - `fb` op een pad met een spatie werkt nog.
- **Verification:** `swift build` en `swift test` groen; de scenario's hierboven kloppen. R1 zelf wordt pas in U6 bewezen, als de schakelaar bestaat.

### U4. Tonen vanuit andere apps

- **Goal:** Een toon-verzoek via `NSFileViewer` opent Filebrowser vooraan met het item geselecteerd.
- **Requirements:** R4, R5, R6; KTD3, KTD7. Vervalt als U1 stop geeft voor deel 2.
- **Dependencies:** U3.
- **Files:** `Sources/Filebrowser/AppDelegate.swift`, `Sources/Filebrowser/GlobalHotkey.swift`.
- **Approach:**
  1. `AppDelegate` installeert in `applicationWillFinishLaunching` een handler voor het event uit U1, leest de URL's met de kernfunctie uit U2 en opent de windows (soort: tonen).
  2. Komt het event bij een koude start na `applicationDidFinishLaunching` (U1), dan opent `applicationDidFinishLaunching` het home-window pas als er na het verwerken van de wachtende events nog geen window is.
  3. Staat Filebrowser na het verzoek niet vooraan, dan haalt de schil hem naar voren met het heropenen uit `GlobalHotkey`, verplaatst naar een functie die beide gebruiken (KTD7).
- **Execution note:** Bouw eerst het scenario met de app gesloten en één file; dat is waar U1 de meeste onzekerheid liet.
- **Test scenarios:** Agent-controleerbaar met `NSFileViewer` tijdelijk globaal op `nl.harmsen.filebrowser` en een klein proefprogramma dat `activateFileViewerSelectingURLs:` aanroept, daarna de sleutel weer weg. Daarbij draait alleen `.build/Filebrowser.app`, met dezelfde voorbereiding als in U3:
  - Covers AE3. Eén file, app open: er komt een window op de map bij en het log of de toestand toont het item geselecteerd.
  - Covers AE4. Drie items in twee mappen: twee windows.
  - Een map tonen: window op de bovenliggende map met de map geselecteerd.
  - Checklist voor HP, na `./publish.sh`, omdat bij een koude start LaunchServices kiest welke kopie start:
  - Eén file tonen met Filebrowser gesloten: de app start met precies één window, op de map van de file (R5).
  - "Show in Finder" in de twee apps uit U1: Filebrowser komt vooraan met het item geselecteerd en in beeld.
  - Met een andere app vooraan en Filebrowser op de achtergrond: na tonen staat Filebrowser vooraan.
  - De sneltoets haalt Filebrowser nog steeds naar voren na het verplaatsen van het heropenen.
- **Verification:** Alle scenario's lukken; er verschijnt geen vraag om Accessibility of automation-toestemming.

### U5. Kern: weergave-instelling en toestand

- **Goal:** Testbare logica voor het lezen en schrijven van `NSFileViewer` en voor de toestand die de schakelaar toont.
- **Requirements:** R7, R8, AS8; KTD3, KTD6.
- **Dependencies:** U1.
- **Files:** `Sources/FilebrowserCore/FileViewerSetting.swift`, `Tests/FilebrowserCoreTests/FileViewerSettingTests.swift`.
- **Approach:**
  1. Een type leest en schrijft de sleutel `NSFileViewer` met CFPreferences. Het domein is in te spuiten: in de app het domein voor alle apps, in de tests een eigen proefdomein dat na elke test wordt opgeruimd.
  2. Een pure functie combineert "map-handler is Filebrowser" en "`NSFileViewer` is Filebrowser" tot aan of uit plus een eventuele extra regel, volgens de tabel in High-Level Technical Design. Vervalt deel 2, dan telt alleen de map-handler.
- **Execution note:** Test-first.
- **Patterns to follow:** `SettingsStore` met ingespoten `UserDefaults` en de bijbehorende tests.
- **Test scenarios:**
  - Geen sleutel: "is Filebrowser" is onwaar.
  - Aanzetten schrijft `nl.harmsen.filebrowser`; daarna is "is Filebrowser" waar.
  - Uitzetten na aanzetten verwijdert de sleutel; hij is daarna afwezig en niet `com.apple.finder`.
  - Sleutel staat op `com.cocoatech.PathFinder`: "is Filebrowser" is onwaar en uitzetten laat de waarde staan.
  - Een lege string als waarde telt als afwezig.
  - Toestand: beide op Filebrowser geeft aan zonder extra regel.
  - Toestand: geen van beide geeft uit zonder extra regel.
  - Toestand: alleen de map-handler op Filebrowser geeft aan met de regel dat tonen nog naar de vorige weergave gaat.
  - Toestand: alleen `NSFileViewer` op Filebrowser geeft aan met de regel dat mappen nog in Finder openen.
  - Toestand zonder deel 2: alleen de map-handler bepaalt aan of uit.
- **Verification:** `swift test` groen; de tests laten het echte globale domein ongemoeid.

### U6. Schakelaar in Settings

- **Goal:** HP zet Filebrowser als standaardweergave aan en weer uit vanuit Settings.
- **Requirements:** R1, R2, R4, R7, R8, R9, R11; AS7, AS8, AS9; KTD2, KTD6.
- **Dependencies:** U4 (of U3 als U4 vervalt), U5.
- **Files:** `Sources/Filebrowser/SettingsWindowController.swift`, `Sources/Filebrowser/AppDelegate.swift`.
- **Approach:**
  1. Settings krijgt onder het opnameveld een schakelaar, bijvoorbeeld "Use Filebrowser instead of Finder for folders and Show in Finder", met een regel voor meldingen eronder. Het venster is nu vast 380 bij 120 punten; het krijgt de hoogte die de inhoud nodig heeft, en de meldingsregels lopen over meerdere regels door.
  2. Bij elk tonen van het venster leest de schakelaar de map-handler via `NSWorkspace.urlForApplication(toOpen:)` met `UTType.folder` en de waarde uit U5, en toont de toestand volgens U5.
  3. Aanzetten: eerst de map-handler met de API uit KTD2, en pas als die zonder fout terugkomt `NSFileViewer`. Uitzetten: map-handler naar Finder, dan `NSFileViewer` weg. Bij een fout of een geweigerde vraag blijft de oude toestand staan en toont de regel de fout (R9). Mislukt de tweede stap, dan wordt de eerste teruggedraaid; mislukt ook dat, dan leest de schakelaar de werkelijke toestand opnieuw en toont die naast de fout. Vervalt deel 2, dan bestaan alleen de stappen voor de map-handler.
  4. Tijdens het wachten op de completion handler is de schakelaar uitgeschakeld.
  5. Bevestigde U1 dat draaiende apps moeten herstarten, dan zegt de regel na een wijziging dat het geldt voor apps die daarna starten.
- **Patterns to follow:** de opbouw en meldingsregel van `SettingsWindowController` voor de sneltoets; `AppDelegate.showSettings` voor het doorgeven van afhankelijkheden.
- **Test scenarios:** Checklist voor HP, in de geïnstalleerde app:
  - Covers AE1. Schakelaar aan, eventuele vraag van macOS bevestigd: met Filebrowser gesloten start `open ~/proj` de app met één window op `~/proj`; met de app open komt er een tweede window bij.
  - `open .` in Terminal in `~/Downloads` opent Filebrowser op `~/Downloads`.
  - Covers AE3. Schakelaar aan: "Show in Finder" op een download in Safari of Chrome, na herstart van die browser, opent Filebrowser met het bestand geselecteerd.
  - Covers AE5. Schakelaar uit: `open ~/proj` en tonen vanuit een net gestarte app openen Finder.
  - Een vraag van macOS weigeren laat de schakelaar uit staan met een melding.
  - Settings sluiten en opnieuw openen toont dezelfde stand als ervoor.
  - Schakelaar aan, daarna in Terminal `defaults delete -g NSFileViewer`: na opnieuw openen van Settings staat de schakelaar aan met de regel dat tonen nog naar de vorige weergave gaat. Uitzetten zet daarna ook de map-handler terug op Finder (AS8).
  - De langste melding (een fout van macOS en de regel over herstarten) is volledig leesbaar in het venster.
  - Na `./publish.sh` staat de schakelaar nog zoals hij stond en draait na `open ~/proj` het proces uit `/Applications`, niet uit `.build` of `~/.Trash` (controle met `ps`).
  - Een dubbelklik op een map in Finder blijft in Finder.
- **Verification:** Alle scenario's lukken en na uitzetten is de beginstand uit U1 terug.

### U7. Documentatie en acceptatie

- **Goal:** De architectuur beschrijft de eindstand en HP heeft een checklist voor deze feature.
- **Requirements:** R10, alle AE's van dit plan.
- **Dependencies:** U6.
- **Files:** `docs/architecture.md`, `docs/acceptance.md`.
- **Approach:**
  1. `docs/architecture.md`: de rij voor `AppDelegate` noemt de map- en toon-verzoeken; nieuwe rijen voor `FileViewerRequest` en `FileViewerSetting`; de sectie met de spike-uitkomst uit U1 wordt een korte beschrijving van het mechanisme; de noodroute uit KTD6 staat er met de exacte commando's (R10).
  2. `docs/acceptance.md` krijgt een sectie "Standaard bestandsweergave" met AE1 tot en met AE5 van dit plan en de HP-scenario's uit U4 en U6. Het oude U16-checkpunt over "Open met" voor mappen komt daar niet meer in voor.
- **Test expectation:** none -- alleen documentatie; het bewijs is de door HP ingevulde checklist.
- **Verification:** HP heeft de nieuwe sectie in `docs/acceptance.md` in de geïnstalleerde app nagelopen en afgevinkt.

---

## Verification Contract

| Poort | Commando | Wanneer |
|---|---|---|
| Bouwen | `swift build` | Na U2 tot en met U6; geen fouten en geen concurrency-waarschuwingen |
| Kerntests | `swift test` | Na U2, U3, U5 en U6; alles groen, ook de bestaande tests |
| Bundel | `scripts/build_app.sh debug` en `release`, daarna `plutil -p` op de `Info.plist` van de bundel | In U3; documenttype alleen in release |
| Lokale app | `./runlocal.sh` | Na U3 en U4; de agent-controleerbare scenario's |
| Installatie | `./publish.sh` | Vóór de HP-checklist van U6 |
| Acceptatie | `docs/acceptance.md`, sectie "Standaard bestandsweergave" | In U7, door HP in de geïnstalleerde app |
| Systeemstand | `defaults read -g NSFileViewer` en `open` op een testmap | Na U1, na elke agentproef in U4 en na uitzetten in U6; de beginstand is terug |

Elke proef die `NSFileViewer` of de map-handler wijzigt, zet die aan het eind terug, ook als de proef faalt.

---

## Definition of Done

- R1 tot en met R11 werken in de geïnstalleerde app, of zijn na een mislukte spike vervallen met de reden in `docs/architecture.md`.
- AE1 tot en met AE5 zijn afgevinkt in `docs/acceptance.md`. Vervalt deel 2, dan AE1, AE2 en het mappen-deel van AE5.
- `swift build` en `swift test` zijn groen op de eindstand.
- De logica van U2 en U5 staat in `FilebrowserCore` en is gedekt door tests; de app-target bevat geen beslislogica die zonder UI te testen was.
- De proefbundel en het proefprogramma uit U1 staan niet in de repo, en de systeemstand van HP is na elke proef teruggezet.
- Mislukte pogingen en experimentele code zijn uit de diff verwijderd.
- `docs/architecture.md` beschrijft de eindstand en de noodroute.
