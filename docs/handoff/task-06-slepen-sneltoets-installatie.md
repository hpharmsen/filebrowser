# Taak 06: slepen-sneltoets-installatie

**Doel:** U15 (klembord, slepen, voortgang), U16 (systeembrede sneltoets, instellingen, `open -a`) en U17 (`publish.sh`, `scripts/fb`, documentatie, acceptatie) uit het plan, in die volgorde.

**Acceptatie:** `swift build` en `swift test` groen; `./publish.sh` met een falende test installeert niets en laat `VERSION` ongewijzigd; `docs/acceptance.md` bestaat met AE1-AE13 en F1-F3, en HP heeft die in de geïnstalleerde app afgevinkt; `docs/architecture.md` beschrijft de eindstand.

**Raakt:** `Sources/Filebrowser/TransferActions.swift`, `FileTableView+DragDrop.swift`, `OperationCenter.swift`, `OperationPanelController.swift`, `GlobalHotkey.swift`, `SettingsWindowController.swift`, `AppDelegate.swift`, `PathBarView.swift`, `FavoritesBarView.swift`, `publish.sh`, `scripts/fb`, `docs/architecture.md`, `docs/acceptance.md`

**Hangt af van:** 03, 04, 05

**Aanpak:**
- **U15:** `TransferPlanner` beslist en `CopyEngine` voert uit (zie de API in `context.md`). `OperationCenter` hoort bij `AppDelegate` en houdt nooit een window vast.
- **U16:** bouw en test eerst het naar voren halen met een vaste combinatie, vóór het instellingenvenster. Werkt het heropenen van de eigen bundel niet na een echte toetsdruk door HP, stop dan en meld het (stop condition in het plan). De standaardsneltoets staat in `Hotkey.standard` in `SettingsStore.swift`.
- **U17:** `publish.sh` volgt de regels uit de globale CLAUDE.md van HP. `./publish.sh` draait HP zelf, net als het eenmalig geven van Full Disk Access.

**Rapporteer terug:** gewijzigde files, de checklist voor HP, de stand van `docs/acceptance.md`, blokkades
