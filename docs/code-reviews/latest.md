# Code Review: 2026-11-24, hele codebase

Scope: `Sources/FilebrowserCore`, `Sources/Filebrowser`, `publish.sh`, `runlocal.sh`, `scripts/`. Excludes: `Tests/`, `docs/`, `assets/`. Swift-project, dus geen ruff: alle findings komen uit een handmatige review, dode code is bewezen met `git grep`.

## Samenvatting
- Totaal findings: 41 (SAFE: 26, LIKELY: 13, RISKY: 2). A-B1, A-B4 en A-B5 vallen samen met A2.5, A10.2 en A10.3 en tellen niet apart.
- Geschatte regels te schrappen: ~95 SAFE, ~75 extra als alle LIKELY-findings doorgaan (kern komt er ~20 bij)

## Bijvangst
- **K-B1** [LIKELY]: verdwijnt de getoonde map en geeft de ouder `noPermission`, dan gooit `BrowserState` de melding "X no longer exists" weg (`_ = complete(...)`).
- **A-B1** [LIKELY]: slepen en droppen lezen rijen uit `state.visibleRows`, de tabel toont `shown`. Tijdens een open rename-cel plus een FSEvents-refresh sleep je het verkeerde item. Fix via 2.5a.
- **A-B5** [LIKELY]: na rename naar een naam die niet bij het filter past selecteert de state een onzichtbaar item; Cmd+Backspace gooit dat weg. Fix in 10.3.
- **A-B2** [RISKY]: `AppDelegate` leest `isDirectoryKey` zonder de symlink te volgen; `fb ~/link-naar-map` opent mogelijk de ouder. Handtest nodig.
- **A-B3** [RISKY]: de favorietenbalk weigert een gedropte symlink naar een map, het contextmenu biedt Add to Favorites er wel voor. Welke kant is bedoeld?
- **A-B4** [SAFE, vervalt met 10.2]: Escape tijdens Laden wist `refreshWaiting` niet; één overbodige herlijsting.
- **K-B2** [SAFE]: `build_app.sh` laat bij elke build een `mktemp -d` achter.
- **A-B6** (docs): `architecture.md:74` zegt dat `gone` naar de ouder navigeert; in werkelijkheid doet de mislukte herlijsting dat (AS13).

## Kern en scripts (K)

### K1. Zware dependencies (0)
Geen externe packages.

### K2. Duplicate code (SAFE: 2, LIKELY: 1)
- **K2.1 [SAFE]**: "eerste vrije naam, exclusief hernoemen, opnieuw bij EEXIST" staat in `CopyEngine.swift:339-349` en `FileOperations.swift:123-128`, plus wrapper `Job.rename` (`CopyEngine.swift:358`). Twee helpers in `FileOperations` (`renameExclusive`, `placeUnderFreeName`). ~8 regels.
- **K2.3 [SAFE]**: `items.first { $0.url == url }` staat in `BrowserState.swift:337` (private), `BrowserWindowController.swift:272`, `ItemActions.swift:40`. Maak `BrowserState.item(_:)` publiek. ~1 regel.
- **K2.2 [LIKELY]**: `publish.sh:10-11` herhaalt de identiteitscheck van `build_app.sh:13-14`. (a) weg uit publish.sh, faalt dan na de tests; (b) laten staan, faalt vóór de tests. 2 regels.

### K3. Speculatieve abstracties (SAFE: 3, LIKELY: 1)
- **K3.1 [SAFE]**: publieke inits alleen door `@testable`-tests gebruikt: `DirectorySize.init`, `ItemIdentity.init`, `MenuModel.Entry.init(_:_:)`. Bewijs: `git grep -nE 'DirectorySize\(|ItemIdentity\(|Entry\('`. ~15 regels.
- **K3.2 [SAFE]**: `CopyEngine.init(planner:)` wordt door niemand meegegeven (`git grep -n "planner:"`). ~2 regels.
- **K3.4 [SAFE]**: `NavigationHistory.goBack/goForward` geven `URL?` terug die productie weggooit. ~2 regels.
- **K3.3 [LIKELY]**: `SettingsStore.sortOrder<T: Codable>` is generiek met één productietype. Concreet maken op `ItemSortOrder`; test `storedSortOrderOfOtherTypeGivesNil` moet dan anders. ~11 regels incl. test.

### K4. Dode code (0)
Elk symbool in `Sources/FilebrowserCore` heeft minstens één aanroeper (`git grep -wn <naam> -- Sources Tests scripts '*.sh'`).

### K5. Defensive checks (0)
`SettingsStore.removeFavorite`-guard en de `assert` in `compress` zijn bewust.

### K6. Verbose patterns (SAFE: 1)
- **K6.1 [SAFE]**: `DirectorySizer.swift:24-44` houdt een losse `skipped` bij en kopieert hem twee keer. ~3 regels.

### K8. Comment-hygiëne (SAFE: 2)
- **K8a [SAFE]**: `CopyEngine.swift:4` "always via a temporary name" klopt niet voor een move op hetzelfde volume.
- **K8b [SAFE]**: WHY toevoegen bij `SettingsStore.swift:98` (`.sortedKeys`), `DirectoryLister.swift:23` (`Result`), `TransferPlanner.swift:42` (`bitPattern`), `CopyEngine.swift:292` (`let job = self`), `BrowserState.swift:131` (KTD4).
- Blijven: DirectoryLister:22,32,42; CopyEngine:121,152,165,246,314,335; DirectoryWatcher:5-6,30,74; ItemSorter:24; ItemFilter:16; BrowserState:280,328; FileOperations:16,50,107,112; ChmodParser:20,32,45; DirectorySizer:22,31; FileItem:57; build_app.sh:20,27; publish.sh:22,26; fb:3.

### K-bijvangst (SAFE: 1, LIKELY: 1)
- **K-B2 [SAFE]**: `rm -r "$icon_tmp"` na de icon-stap in `build_app.sh`. +1 regel.
- **K-B1 [LIKELY]**: zie Bijvangst. +2 regels.

## AppKit-laag (A)

### A1. Zware dependencies (0)

### A2. Duplicate code (SAFE: 5, LIKELY: 3)
- **A2.1 [SAFE]**: `count == 1 ? "“naam”" : "N items"` staat vier keer (`ItemActions.swift:98,165,182`, `OperationCenter.swift:60`). Eén helper. ~3 regels.
- **A2.4 [SAFE]**: `shown.items[shown.rows[row]]` zes keer en rij-op-naam twee keer in `BrowserWindowController`. Helpers `item(_:)` en `row(named:)`. ~2 regels.
- **A2.6 [SAFE]**: `"“\(name)” already exists."` twee keer in `ItemActions`. ~1 regel.
- **A2.7 [SAFE]**: `$0 == .move || $0 == .moveAcrossVolumes` in `TransferActions.swift:41` en `OperationCenter.swift:58`. `TransferPlanner.Decision.isMove`. ~1 regel.
- **A2.8 [SAFE]**: `firstResponder is FileTableView` in `ItemActions.swift:48` en `TransferActions.swift:30`. `listHasFocus` op de controller. 0 regels, één bron.
- **A2.5 [LIKELY]**: `FileTableView+DragDrop.item(at:)` dupliceert de rij-mapping via `state.visibleRows` (zie A-B1). (a) via helper A2.4, ~3 regels; (b) forwarders opheffen en logica in BWC, ~25 regels.
- **A2.2 [LIKELY]**: `ItemActions.mainMenu` is de omgekeerde van `ContextMenuBuilder.selectors`, met lelijke `#selector(... as ...)`-casts. Afleiden uit één tabel. ~5 regels.
- **A2.3 [LIKELY]**: de vier sneltoetsen staan in `ContextMenuBuilder.swift:86-91` en `MainMenu.swift:54-57`. Eén tabel. ~4 regels.

### A3. Speculatieve abstracties (SAFE: 2)
- **A3.1 [SAFE]**: `@objc protocol MenuActions` (`MainMenu.swift:3-15`) heeft geen conformer; `#selector` direct naar de echte klassen. Selector-strings blijven gelijk. Bewijs: `git grep -n "MenuActions"`. 12 regels.
- **A3.2 [SAFE]**: `PreviewPaneController.acceptsQuickLook` is een U10-stubrest (`git grep -n acceptsQuickLook`). 3 regels.

### A4. Dode code (SAFE: 2, LIKELY: 1)
- **A4.1 [SAFE]**: returnwaarde van `AppDelegate.openWindow` wordt nergens gebruikt (`git grep -n "openWindow("`). 2 regels.
- **A4.3 [SAFE]**: `FavoritesBarView.height` alleen intern gebruikt; inline. 1 regel.
- **A4.2 [LIKELY]**: fallback `?? controller?.state.commandTargets` in `ItemActions.targets(_:)` wordt alleen door contextmenu-items aangeroepen. 1 regel.

### A5. Defensive checks (SAFE: 2, LIKELY: 1)
- **A5.1 [SAFE]**: `!urls.isEmpty`-guards in `TransferActions:17` en `ItemActions:97,135,163`; de kern stuurt nooit lege targets. ~3 regels.
- **A5.3 [SAFE]**: `allowsEmptySelection = true` is de standaard. 1 regel.
- **A5.2 [LIKELY]**: `listing?.task.cancel()` in `startListing` is overbodig zolang de kern eerst `.cancelListing` stuurt. 1 regel.

### A6. Verbose patterns (SAFE: 3, LIKELY: 1)
- **A6.1 [SAFE]**: associated object in `FileTableView+Keyboard.swift:98-108`; gewone property op `FileTableView`. ~7 regels.
- **A6.3 [SAFE]**: `windowWillClose` stopt de watcher met de hand; `watch(nil)` plus `cancelListing()`-helper (ook op `:167-169`, `:178`). ~3 regels.
- **A6.4 [SAFE]**: `var arrived` met switch wordt een `switch`-expressie. 3 regels.
- **A6.2 [LIKELY]**: `ItemActions.path(_:)` stript zelf de slash; `standardizedFileURL.path` doet dat ook. Raakt de Copy Path-uitvoer, ongetest. 4 regels.

### A7. Nutteloze wrappers (LIKELY: 1)
- **A7.2 [LIKELY]**: `Logger`-extension in `GlobalHotkey.swift:66-68` voor één aanroep. 3 regels.

### A8. Comment-hygiëne (SAFE: 2)
- **A8a [SAFE]**: `BrowserWindowController.swift:69` "Hooks for the other shell files" wordt `// MARK: Interface`; `ItemActions.swift:205` herhaalt de class-doc.
- **A8b [SAFE]**: WHY toevoegen bij `BrowserWindowController.swift:173` (watcher terug na afgebroken lijsting), `:230` (verouderd event), `:283` (op naam, KTD21), `:486` (holding priority).
- Blijven: GlobalHotkey:15,19,34,45,58; BrowserWindowController:74,140,219; InputSheets:9; FileTableView+Keyboard:15; FileTableView+DragDrop:10; PreviewPaneController:45; AppDelegate:17; OperationCenter:6,47; ContextMenuBuilder:85; FavoritesBarView:128; SettingsWindowController:84.

### A9. Naamgeving (SAFE: 1)
- **A9.1 [SAFE]**: `FavoritesBarView.exists(_:)` controleert een bestaande map; hernoem naar `isExistingDirectory`.

### A10. Logica die in de kern hoort (LIKELY: 3)
- **A10.3 [LIKELY]**: item terugzoeken op naam na navigeren (`BrowserWindowController.swift:34,90-101,234-241`) naar `Input.navigate(URL, select:)`, met test. Lost A-B5 mee op. Schil ~22 regels minder, kern ~10 erbij.
- **A10.2 [LIKELY]**: KTD7-samenvoegen van wijzigingen tijdens een lijsting (`:30,74-78,198-201`) naar `BrowserState`, met test. Lost A-B4 op. Schil ~10 minder, kern ~6 erbij.
- **A10.1 [LIKELY]**: scrollen naar een verdere voorouder (`:94-95,243-247`) naar `BrowserState.complete()`. Schil ~8 minder, kern ~3 erbij.

## Applied-log (SAFE-set)

Alle 26 SAFE-findings: `applied`. Geen reverts. Netto 21 files, 126 regels erbij, 155 eraf (inclusief nieuwe WHY-comments).

| Finding | Status | Wat er gebeurde |
|---|---|---|
| K2.1 | applied | `FileOperations.renameExclusive` en `placeUnderFreeName`; `Job.rename` weg. `compress` probeert nu ook opnieuw bij `ENOTEMPTY`, net als CopyEngine al deed |
| K2.3 | applied | `BrowserState.item(_:)` publiek, gebruikt in BWC en ItemActions |
| K3.1 | applied | drie publieke inits weg; `MenuModel` gebruikt `Entry(action:isEnabled:)` |
| K3.2 | applied | `let planner = TransferPlanner()` |
| K3.4 | applied | `goBack`/`goForward` zonder returnwaarde; NavigationHistoryTests controleren de stapels |
| K6.1 | applied | `DirectorySizer` zonder losse `skipped` |
| K8a, K8b | applied | comment rechtgezet, vijf WHY-comments erbij |
| K-B2 | applied | `rm -r "$icon_tmp"` in `build_app.sh` |
| A2.1 | applied | `ItemActions.subject(_:)`, ook gebruikt in OperationCenter |
| A2.4 | applied | `item(_:)` en `row(named:)` in BWC; DragDrop ongemoeid (A2.5) |
| A2.6, A2.8 | applied | één tekst voor "already exists"; `listHasFocus` op BWC |
| A2.7 | applied | `TransferPlanner.Decision.isMove` |
| A3.1 | applied | `MenuActions` weg; selectorstrings ongewijzigd (`newWindow:`, `showSettings:`, `goBack:`, `goForward:`, `editPath:`, `rename:`, `duplicate:`, `copyPath:`, `moveToTrash:`, `moveHere:`) |
| A3.2, A4.1, A4.3, A5.1, A5.3 | applied | stubrest, dode returnwaarde, inline hoogte, lege-guards en standaardwaarde weg |
| A6.1, A6.3, A6.4 | applied | `keyRoute` als property; `cancelListing()` en `watch(nil)`; switch-expressie |
| A8a, A8b, A9.1 | applied | stubcomment weg, vier WHY-comments erbij, `isExistingDirectory` |

**Gate** (baseline: build schoon, 262 tests groen):
1. `swift build` na `touch` van alle bronnen: 0 regels met `warning:` of `error:`, `Build complete!`.
2. `swift test`: `Test run with 262 tests in 17 suites passed after 29.341 seconds.`
3. Import-smoke: valt samen met de volledige build van beide modules.
4. Entrypoint-smoke: `scripts/build_app.sh debug` bouwt en signeert de bundel; de app draait na 4 seconden nog (pid 47958), daarna afgesloten. Geen achtergebleven `mktemp`-map.

## Applied-log (LIKELY-ronde)

Twaalf findings kregen "fixen", allemaal `applied`. Kernfixes eerst met een rode test (volgorde K-B1, A10.2, A10.3, A10.1, omdat A10.3 de wachtrij van A10.2 nodig heeft).

| Finding | Status | Wat er gebeurde |
|---|---|---|
| K-B1 | applied | melding blijft staan bij onleesbare ouder; test `refreshOfVanishedDirectoryIntoUnreadableParentKeepsMessageAS13` |
| A10.2 + A-B4 | applied | wachtende refresh in `BrowserState`, Escape wist hem; `refreshWaiting` uit de schil; drie tests |
| A10.3 + A-B5 | applied | `Input.navigate(URL, select:)`; selecteert alleen een zichtbaar item; vier tests |
| A10.1 | applied | `complete()` scrolt naar de oorsprong bij elke voorouder; `child(of:)`, `afterArrival`, `applyAfterArrival` weg |
| A2.5 (a) + A-B1 | applied | slepen leest via `controller.item(row)` uit `shown` |
| A2.2 | applied | `ItemActions.actions` is de inverse van `ContextMenuBuilder.selectors`; `rename:`, `duplicate:`, `copyPath:`, `moveToTrash:` valideren als voorheen |
| A2.3 | applied | één `ContextMenuBuilder.shortcuts`-tabel voor beide menu's |
| K3.3 | applied | sortering concreet op `ItemSortOrder`; test `storedSortOrderOfOtherTypeGivesNil` weg |
| A6.2 | applied | `standardizedFileURL.path` op vijf plekken, helper weg |
| A7.2, A4.2, A5.2 | applied | Logger inline, fallback weg, dubbele cancel weg |

**Gedragswijzigingen om te weten:** Go to Path naar een verborgen bestand (`~/.zshrc`) opent `~` zonder selectie, omdat het lege filter dotfiles verbergt. Na rename naar een naam die het filter verbergt, kan de AS12-regel een zichtbare buur selecteren.

**Gate** (baseline 262 groen):
1. `swift build` na `touch` van alle bronnen: 0 regels met `warning:` of `error:`.
2. `swift test`: `Test run with 270 tests in 17 suites passed after 29.993 seconds.` (262 + 9 nieuw − 1 verwijderd)
3. Import-smoke: volledige build van beide modules.
4. Entrypoint-smoke: bundel gebouwd en gesigneerd, app draaide na 5 seconden nog.

## Besloten: blijft
- **K2.2**: identiteitscheck in `publish.sh` blijft, zodat publish faalt vóór de tests.

## Nog te doen
- **A-B6** (docs): `architecture.md:74` over `gone` rechtzetten.

## Na de review
- **A-B2**: `fb` met een symlink naar een map resolvet eerst voor de mapcontrole (`isDirectoryKey` volgt de laatste symlink niet, nagegaan: raw `false`, resolved `true`); het window houdt het logische pad.
- **A-B3**: een gedropte symlink naar een map wordt favoriet als de gelinkte map.
