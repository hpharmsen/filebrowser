# Context voor de schil (U10-U17)

Lees eerst `docs/architecture.md` (indeling, gegevensstroom, raakvlakken) en de Goal Capsule, KTD1-KTD21 en het Keyboard contract in het plan. Hieronder alleen wat daar niet staat.

## Beslissingen tijdens de bouw van de kern

- **Sorteren zit nooit in `BrowserState`.** `.sortBy` geeft `saveSortOrder` plus een herlijsting (`list` met nieuw volgnummer) via dezelfde weg als `.refresh`: geen toestand laden, filter, focus en selectie blijven staan. De schil lijst opnieuw met de nieuwe `ItemSortOrder` en levert `itemsArrived(items, order:, sequence:)`.
- **`DirectoryWatcher` telt kinderen en kleinkinderen mee** (een wijziging in `sub/x` verandert de getoonde datum van `sub`). Vanaf diepte 3 genegeerd.
- **Keep Both geeft `a 2.txt`** (Finder), niet een `copy`-naam.
- **chmod volgt BSD `setmode`**, ook een kale `-w` houdt rekening met de umask. Octaal alleen 3 of 4 cijfers.
- **Geheugen:** ongeveer 540 bytes per item (54 MB bij 100.000), onder de grens van 60 MB maar boven de schatting van 400. Niet door een test bewaakt.

## API-valkuilen voor de schil

- `BrowserState` is een waardetype: `mutating handle(_ input: Input, at now: ContinuousClock.Instant = .now) -> [Effect]`. Selectie is in URL's; herlijsten zoekt de selectie terug op naam.
- `DirectoryWatcher`: de handler draait op de eigen queue van de watcher. **Roep `stop()` nooit aan vanuit de handler** (deadlock): spring eerst naar de main actor. **Roep altijd `stop()` aan** bij navigeren en sluiten: de FSEvents-stream houdt de watcher vast, zonder `stop()` lekt hij. Een verdwenen map geeft `.gone`; een hernoemde map geeft `.changed`.
- `DirectoryLister.list(_:order:)` is `@concurrent async throws(ListingError)`; afbreken via task-cancellation.
- `CopyEngine.run(...)` annuleer je door de aanroepende task te annuleren; er is geen `cancel()`. Conflictvraag via de async `resolve`-callback (`Answer(choice, forAll:)`).
- `SettingsStore` (main actor): notificatie `SettingsStore.didChange`, soort in `userInfo[SettingsStore.changeKey]` (`favorites`, `sortOrder`, `hotkey`). Sortering per map is generiek opgeslagen: `sortOrder(for:as: ItemSortOrder.self)`; de aanroeper kiest de standaard (naam oplopend).
- `FileOperations.trash` herkent "geen prullenbak" aan `CocoaError(.featureUnsupported)`. Alleen met een nagebootste fout getest, niet op een echt volume.

## Hoe draaien en testen

- `swift build` en `swift test` in de hoofdmap. Benchmarks: `swift test -c release` (niet `swift build -c release --build-tests`, dat faalt op `@testable`).
- App: `./runlocal.sh` bouwt `.build/Filebrowser.app` via `scripts/build_app.sh debug`, signeert en opent hem. Elke build verplaatst de oude bundel naar de prullenbak (regel van HP: geen `rm -rf`).
- **UI-scenario's kan een agent hier niet zelf zien**: geen schermopname-rechten en geen System Events (Accessibility). Afspraak met HP: elke UI-unit levert een korte checklist uit de testscenario's van het plan, die HP in de gebouwde app afloopt.

## Doodlopende wegen

- **Screenshots, `screencapture`, `osascript` met System Events**: geweigerd door ontbrekende TCC-rechten. Niet opnieuw proberen, ga direct naar de checklist voor HP.
- **`osascript` op Finder** (om Finder-namen vast te leggen): hangt op de automation-toestemming tot de timeout. De Finder-namen in `CopyNamingTests` zijn daarom niet tegen Finder gecontroleerd.
- **`xcrun ictool`** is een andere tool dan de renderer. Het `.icon` renderen gaat met `/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool <icon> --export-image --output-file x.png --platform macOS --rendition Default --width 512 --height 512 --scale 1`.
- **Shell:** `cp` is een alias voor `cp -i` en wacht op een vraag (gebruik `cat a > b`); zsh splitst `$F` niet op spaties (gebruik een array `F=(...)`); `rm -rf` wordt door een hook geblokkeerd (gebruik `trash`); een `for`-lus met meerdere `git commit`s werd door de veiligheidscheck tegengehouden, gewone losse commits werken.
- **Parallelle workers in één werkmap**: elke worker een eigen `swift test --scratch-path <eigen map>`, anders blokkeren ze elkaars `.build`. Terwijl een worker tests tegen een nog niet bestaand type schrijft, bouwt de gedeelde test-target niet. Verifieer dan in een schone export: `git archive HEAD | tar -x -C <map>` plus de eigen bestanden.
- **Werkwijze die goed werkte (TDD met subagents):** worker schrijft in fase 1 tests plus een stub die compileert maar faalt, stopt en rapporteert; de orchestrator commit rood (`test(Ux): ... (rood)`) en stuurt "fase 2" via SendMessage; de worker implementeert; de orchestrator verifieert zelf en commit groen. Workers committen nooit.
- **Swift:** `(1...).lazy.map(f)` met een niet-escapende closure kiest stil de gewone `Sequence.map` en loopt oneindig (3,6 GB). Gebruik een `while`-lus.

## Open vragen aan HP

1. Mag `scripts/build_app.sh` de oude bundel in `.build` gewoon verwijderen in plaats van naar de prullenbak verplaatsen?
2. Zal KTD12 in het plan rechtgezet worden? `NSRunningApplication.activate(options:)` is niet uitgefaseerd, alleen de optie `ignoringOtherApps`. De keuze voor heropenen via `NSWorkspace` blijft staan.
3. De Finder-namen (`a copy.txt`, `a copy 2.txt`, `archive.tar copy.gz`, Keep Both `a 2.txt`, `Archive 2.zip`) graag eenmalig in Finder op macOS 27 controleren.
