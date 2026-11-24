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

- **Objective:** Bestanden die een andere app "in Finder toont" komen in Filebrowser terecht in plaats van in Finder. HP zet dat met één schakelaar aan en net zo makkelijk weer uit.
- **Means:** De globale default `NSFileViewer` krijgt de bundle-ID van Filebrowser (KTD1). Een toon-verzoek komt binnen via de bestaande `application(_:open:)` (KTD2). Een pure kernfunctie bepaalt welke windows dat oplevert (KTD3).
- **Authority:** Bij productgedrag winnen de R-IDs, daarna de Assumptions (AS-IDs). Bij techniek winnen de KTD's van dit plan. De rest van `docs/plans/2026-11-24-001-feature-filebrowser-plan.md` blijft gelden, ook KTD13: Filebrowser declareert geen documenttype en staat niet in "Open met" voor mappen.
- **Execution profile:** Bestaande app. Kernlogica test-first in `FilebrowserCore`, dan de schil met een checklist die HP naloopt, want agents zien de UI niet.
- **Finishes and ships:** De uitvoerder levert U2 tot en met U6. HP loopt de checklist in `docs/acceptance.md` na in de geïnstalleerde app en installeert zelf met `./publish.sh`.

---

## Product Contract

### Summary

Filebrowser wordt op verzoek de weergave voor "Show in Finder" vanuit andere apps. Een schakelaar in Settings zet het aan en uit. Zonder die schakelaar verandert er niets.

### Problem Frame

Filebrowser vervangt Finder voor dagelijks navigeren (`docs/doel.md`), maar "Show in Finder" in VS Code, Xcode of de downloadlijst van een browser gaat nog naar Finder. HP belandt dan in Finder en moet het bestand in Filebrowser opnieuw opzoeken.

Mappen openen vanuit Terminal of andere apps (`open ~/proj`) blijft bij Finder: macOS 27 laat de standaard-handler voor `public.folder` niet omzetten (zie `docs/architecture.md`, sectie Standaard bestandsweergave).

### Requirements

- R1. Met de schakelaar aan opent "Show in Finder" vanuit een app die de systeemweergave volgt Filebrowser vooraan, met de map van het item open en het item geselecteerd.
- R2. Start de app door een toon-verzoek, dan staat er precies één window per getoonde map en geen extra window in home.
- R3. Een verzoek met items in verschillende mappen geeft één window per map.
- R4. Eén schakelaar in Settings zet het aan of uit. Bij het openen van Settings toont de schakelaar de werkelijke waarde van `NSFileViewer`.
- R5. Uitzetten maakt Finder weer de weergave. Staat `NSFileViewer` op een andere app, dan laat Filebrowser die staan.
- R6. Settings zegt dat een wijziging geldt voor apps die daarna starten, en zegt het als opslaan mislukt.
- R7. `docs/architecture.md` beschrijft hoe Finder terugkomt zonder dat Filebrowser start.

### Acceptance Examples

- AE1. **Covers R1.** Schakelaar aan, VS Code daarna gestart: "Reveal in Finder" op `~/proj/notes.md` opent een window op `~/proj` met `notes.md` geselecteerd en in beeld.
- AE2. **Covers R2.** Schakelaar aan, Filebrowser gesloten: "Show in Finder" op een download start Filebrowser met precies één window, op `~/Downloads`, met de download geselecteerd.
- AE3. **Covers R3.** Een toon-verzoek voor `~/proj/a.txt`, `~/proj/b.txt` en `~/Downloads/c.pdf` geeft twee windows: `~/proj` met `a.txt` geselecteerd en `~/Downloads` met `c.pdf` geselecteerd.
- AE4. **Covers R5.** Schakelaar uit, app daarna gestart: "Show in Finder" komt weer in Finder uit.

### Scope Boundaries

- Mappen openen via LaunchServices (`open ~/proj`, `open .`, een map die een andere app opent) blijft bij Finder.
- Bureaublad, Dock, open- en bewaarvensters en apps die Finder hard aanspreken via AppleScript of bundle-ID blijven bij Finder.

#### Deferred to Follow-Up Work

- Een getoond verborgen item (naam met een punt) selecteren: nu opent de map zonder selectie, omdat `BrowserState` alleen zichtbare rijen selecteert. Trigger: HP toont een verborgen file vanuit een andere app en mist de selectie.
- Meerdere items in één map allemaal selecteren: nu wordt alleen het eerste geselecteerd (AS2). Trigger: HP toont regelmatig meerdere items tegelijk en mist de rest.
- Een bestaand window op dezelfde map hergebruiken in plaats van een nieuw window (AS1). Trigger: HP sluit na tonen geregeld dubbele windows.

### Dependencies / Assumptions

- Zelfde machine en toolchain als plan 001: macOS 27, Swift 6.4, de Apple Development-identiteit uit de keychain.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **Tonen via de globale default `NSFileViewer`.** Schrijven gebeurt met CFPreferences in het domein voor alle apps, huidige gebruiker, elke host (gelijk aan `defaults write -g`). Uitzetten verwijdert de sleutel alleen als die op de eigen bundle-ID staat en schrijft nooit `com.apple.finder`. Apps lezen `NSFileViewer` bij hun start; een app die al draait volgt de wijziging pas na een herstart. `open -R` volgt de instelling ook. CFPreferences zit in CoreFoundation en mag dus in de kern.
- KTD2. **Geen documenttype, geen eigen Apple Event.** Een toon-verzoek komt binnen als `odoc` en dus via `application(_:open:)`, bij een koude start vóór `applicationDidFinishLaunching`, met alle items in één aanroep. De bundel heeft daarvoor geen `CFBundleDocumentTypes` nodig. De bestaande koude-startregel (`if controllers.isEmpty { openWindow() }`) geeft dan vanzelf precies één window (R2).
- KTD3. **Van URL's naar windows is kernlogica.** `FilebrowserCore` krijgt een pure functie die URL's omzet naar windows, elk met een map en hooguit één te selecteren naam. Of een pad bestaat en een map is, krijgt de functie als ingespoten opzoeking, zodat de tests geen bestanden nodig hebben. De schil roept per window de bestaande invoer `navigate(_:select:)` van `BrowserState` aan; `BrowserState` verandert niet.
- KTD4. **Openen en tonen zijn niet te onderscheiden.** `open -a Filebrowser <pad>`, `fb <pad>` en een toon-verzoek geven hetzelfde event (`odoc` met een bookmark). Daarom één regel voor alle drie: een map opent zichzelf, een file of pakket opent zijn map met het item geselecteerd.
- KTD5. **Naar voren komen.** `NSApp.activate()` werkt niet vanuit de achtergrond (KTD12 van plan 001). Komt Filebrowser na een toon-verzoek niet vooraan, dan gebruikt de schil hetzelfde heropenen van de eigen bundel als de sneltoets, als gedeelde functie en niet als kopie uit `GlobalHotkey`. Dit gebeurt alleen als de HP-checklist van U3 het nodig maakt.

### Assumptions

- AS1. Elk verzoek opent een nieuw window, ook als er al een window op die map staat (AS6 van plan 001).
- AS2. Meerdere items in één map geven één window waarin het eerste item uit het verzoek geselecteerd is. Een map en een file in die map in één verzoek geven ook één window, met de file geselecteerd.
- AS3. Een getoonde map opent die map zelf, niet de bovenliggende map met de map geselecteerd (KTD4).
- AS4. Een file openen via `open -a` of `fb` opent voortaan de map met de file geselecteerd; nu gebeurt dat zonder selectie.
- AS5. Een pakket zoals `Safari.app` telt als item, niet als map: het opent `/Applications` met `Safari.app` geselecteerd.
- AS6. Een pad dat niet bestaat valt uit het verzoek. Blijft er niets over bij een koude start, dan opent het gewone home-window.
- AS7. Een symlink naar een map wordt behandeld als map en geopend op het logische pad (AS8 van plan 001).
- AS8. De schakelaar staat standaard uit. `./publish.sh` zet hem niet aan of uit.
- AS9. De teksten in Settings zijn Engels, net als de rest van de app.

### Risks

| Risico | Gevolg | Maatregel |
|---|---|---|
| LaunchServices start een kopie uit `.build` of `~/.Trash` bij een toon-verzoek | Een oude of debug-versie toont het item | Checklist: na tonen met `ps` controleren welk pad draait |
| Filebrowser start niet meer terwijl hij de weergave is | "Show in Finder" doet niets | Noodroute `defaults delete -g NSFileViewer`, in `docs/architecture.md` (R7) |
| Filebrowser komt na een toon-verzoek niet vooraan | Window opent achter de huidige app | KTD5, op grond van de checklist |

---

## Implementation Units

| # | Task | Touches | Depends on |
|---|------|---------|------------|
| U1 | Spike (afgerond) | `docs/architecture.md` | - |
| U2 | Kern: URL's naar windows | `Sources/FilebrowserCore/FileViewerRequest.swift`, `Tests/FilebrowserCoreTests/FileViewerRequestTests.swift` | U1 |
| U3 | Verzoeken openen met selectie | `Sources/Filebrowser/AppDelegate.swift`, `Sources/Filebrowser/BrowserWindowController.swift` | U2 |
| U4 | Kern: weergave-instelling | `Sources/FilebrowserCore/FileViewerSetting.swift`, `Tests/FilebrowserCoreTests/FileViewerSettingTests.swift` | U1 |
| U5 | Schakelaar in Settings | `Sources/Filebrowser/SettingsWindowController.swift`, `Sources/Filebrowser/AppDelegate.swift` | U3, U4 |
| U6 | Documentatie en acceptatie | `docs/architecture.md`, `docs/acceptance.md` | U5 |

U2 en U4 kunnen naast elkaar. U3 en U5 schrijven allebei `AppDelegate.swift` en lopen na elkaar.

### U1. Spike (afgerond)

De uitkomst staat in `docs/architecture.md`, sectie Standaard bestandsweergave.

### U2. Kern: URL's naar windows

- **Goal:** Eén testbare plek die bepaalt welke windows een verzoek oplevert.
- **Requirements:** R1, R2, R3; AS2 tot en met AS7; KTD3, KTD4.
- **Approach:** Een functie neemt de URL's en een opzoeking (bestaat niet, map, of item) en geeft windows terug in volgorde van eerste voorkomen, gegroepeerd op het gestandaardiseerde pad van de map.
- **Execution note:** Test-first.
- **Patterns to follow:** `Sources/FilebrowserCore/ItemFilter.swift` voor een pure functie met een kleine publieke API.
- **Test scenarios:**
  - Map `/Users/hp/proj`: één window op `/Users/hp/proj`, geen selectie.
  - Covers AE1. File `/Users/hp/proj/notes.md`: window op `/Users/hp/proj` met `notes.md`.
  - Pakket `/Applications/Safari.app` (opzoeking zegt item): window op `/Applications` met `Safari.app`.
  - `/` (map): window op `/` zonder selectie.
  - Covers AE3. `~/proj/a.txt`, `~/proj/b.txt` en `~/Downloads/c.pdf`: twee windows, `~/proj` met `a.txt` en `~/Downloads` met `c.pdf`, in die volgorde.
  - Map `/Users/hp/proj` en file `/Users/hp/proj/a.txt` in één verzoek: één window met `a.txt`.
  - `/Users/hp/proj/` en `/Users/hp/proj/../proj/a.txt`: één window.
  - Een pad dat niet bestaat valt weg; alleen dat pad gevraagd geeft een lege lijst.
  - Een lege lijst URL's geeft een lege lijst windows.
  - Symlink naar een map (opzoeking zegt map): window op het pad van de symlink zelf.
- **Verification:** `swift test` groen; de kern importeert geen AppKit.

### U3. Verzoeken openen met selectie

- **Goal:** Een toon-verzoek, `open -a` en `fb` openen de windows uit U2, met het item geselecteerd.
- **Requirements:** R1, R2, R3; AS4, AS6; KTD2, KTD5.
- **Approach:**
  1. `BrowserWindowController` krijgt bij het maken een optionele naam om te selecteren en geeft die door aan `navigate(_:select:)`. `AppDelegate.openWindow` geeft hem door.
  2. `AppDelegate.application(_:open:)` laat de kernfunctie uit U2 de windows bepalen; de opzoeking leest `isDirectoryKey` en `isPackageKey` na het oplossen van symlinks. De koude-startregel blijft.
- **Test scenarios:** Agent-controleerbaar met `./runlocal.sh`, daarna alleen `.build/Filebrowser.app` actief (controle met `ps`):
  - `open -b nl.harmsen.filebrowser ~/proj/notes.md` opent een window op `~/proj` met `notes.md` geselecteerd.
  - Een proefprogramma dat `activateFileViewerSelectingURLs:` aanroept met `-NSFileViewer nl.harmsen.filebrowser` als argument (geen globale wijziging) opent bij drie items in twee mappen twee windows.
  - Checklist voor HP, na `./publish.sh`:
  - Covers AE2. Met Filebrowser gesloten start een toon-verzoek de app met precies één window.
  - Met een andere app vooraan en Filebrowser op de achtergrond staat Filebrowser na tonen vooraan. Zo niet: KTD5 uitvoeren.
  - `fb ~/proj` en `fb` op een pad met een spatie werken zoals in U17 van plan 001.
- **Verification:** `swift build` en `swift test` groen; de scenario's kloppen.

### U4. Kern: weergave-instelling

- **Goal:** Testbare logica voor lezen en schrijven van `NSFileViewer`.
- **Requirements:** R4, R5; KTD1.
- **Approach:** Een type leest en schrijft de sleutel `NSFileViewer` met CFPreferences. Het domein is in te spuiten: in de app het domein voor alle apps, in de tests een eigen proefdomein dat na elke test wordt opgeruimd. Aanzetten en uitzetten geven terug of opslaan lukte.
- **Execution note:** Test-first.
- **Patterns to follow:** `SettingsStore` met ingespoten `UserDefaults` en `TestDefaults` in de tests.
- **Test scenarios:**
  - Geen sleutel: uit.
  - Aanzetten schrijft de eigen bundle-ID; daarna aan.
  - Uitzetten na aanzetten verwijdert de sleutel; hij is daarna afwezig en niet `com.apple.finder`.
  - Sleutel op `com.cocoatech.PathFinder`: uit, en uitzetten laat de waarde staan.
  - Een lege string als waarde: uit.
- **Verification:** `swift test` groen; de tests laten het echte globale domein ongemoeid.

### U5. Schakelaar in Settings

- **Goal:** HP zet Filebrowser als weergave aan en uit vanuit Settings.
- **Requirements:** R4, R5, R6; AS8, AS9.
- **Approach:**
  1. Settings krijgt onder het opnameveld een schakelaar "Use Filebrowser for Show in Finder" met een meldingsregel eronder. Het venster krijgt de hoogte die de inhoud nodig heeft in plaats van vast 120 punten.
  2. Bij elk tonen van het venster leest de schakelaar de waarde uit U4.
  3. Na een wijziging zegt de regel dat het geldt voor apps die daarna starten. Mislukt opslaan, dan springt de schakelaar terug en zegt de regel dat.
- **Patterns to follow:** de opbouw en meldingsregel van `SettingsWindowController` voor de sneltoets; `AppDelegate.showSettings` voor het doorgeven van afhankelijkheden.
- **Test scenarios:** Checklist voor HP, in de geïnstalleerde app:
  - Covers AE1. Schakelaar aan, VS Code herstart: "Reveal in Finder" opent Filebrowser met het item geselecteerd.
  - Covers AE4. Schakelaar uit, app herstart: "Show in Finder" opent Finder.
  - Settings sluiten en opnieuw openen toont dezelfde stand. Na `defaults delete -g NSFileViewer` in Terminal toont Settings uit.
  - Na `./publish.sh` staat de schakelaar nog zoals hij stond.
- **Verification:** Alle scenario's lukken en na uitzetten geeft `defaults read -g NSFileViewer` een fout.

### U6. Documentatie en acceptatie

- **Goal:** De architectuur beschrijft de eindstand en HP heeft een checklist.
- **Requirements:** R7, alle AE's.
- **Approach:**
  1. `docs/architecture.md`: de rij voor `AppDelegate` noemt toon-verzoeken; nieuwe rijen voor `FileViewerRequest` en `FileViewerSetting`; de spike-sectie beschrijft het mechanisme en de noodroute (R7).
  2. `docs/acceptance.md` krijgt een sectie "Standaard bestandsweergave" met AE1 tot en met AE4 en de HP-scenario's uit U3 en U5.
- **Test expectation:** none, alleen documentatie.

---

## Verification Contract

| Poort | Commando | Wanneer |
|---|---|---|
| Bouwen | `swift build` | Na U2 tot en met U5; geen fouten en geen concurrency-waarschuwingen |
| Kerntests | `swift test` | Na U2 tot en met U5; alles groen, ook de bestaande tests |
| Lokale app | `./runlocal.sh` | Na U3; de agent-controleerbare scenario's |
| Systeemstand | `defaults read -g NSFileViewer` | Na elke agentproef: de sleutel is afwezig |
| Acceptatie | `docs/acceptance.md`, sectie "Standaard bestandsweergave" | Door HP in de geïnstalleerde app |

---

## Definition of Done

- R1 tot en met R7 werken in de geïnstalleerde app.
- AE1 tot en met AE4 zijn afgevinkt in `docs/acceptance.md`.
- `swift build` en `swift test` zijn groen op de eindstand.
- De logica van U2 en U4 staat in `FilebrowserCore` en is gedekt door tests.
- `docs/architecture.md` beschrijft de eindstand en de noodroute.
