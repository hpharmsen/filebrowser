# Handoff: Filebrowser-schil (U10-U17)

**Geschreven:** 2026-11-24
**Reden:** de kern (U1-U9, U18) is af en gemerged; de schil past niet meer in deze sessie. Zo afgesproken met HP.

## Staat

- Branch: `main`
- Worktree: geen (de worktree `feat-filebrowser-core` is gemerged en opgeruimd)
- WIP-commit: geen, er was niets onafgemaakt. Laatste commit op main: `5d22844` (merge van de kern)
- Plan: `docs/plans/2026-11-24-001-feature-filebrowser-plan.md`
- Tests: 250 groen in debug, 252 in release (met benchmarks), 0 rood, 0 waarschuwingen

## Taken

| # | Taak | Status | Hangt af van | Raakt |
|---|------|--------|--------------|-------|
| 01 | window-en-haakjes (U10) | done (checklist HP open) | - | `Sources/Filebrowser/AppDelegate.swift`, `MainMenu.swift`, `BrowserWindowController.swift`, `FileTableView.swift`, `PathBarView.swift` + stubs van alle overige app-bestanden |
| 02 | toetsroute (U19) | done (checklist HP open) | 01 | `Sources/Filebrowser/FileTableView+Keyboard.swift` |
| 03 | favorietenbalk (U13) | done (checklist HP open) | 01 | `Sources/Filebrowser/FavoritesBarView.swift` |
| 04 | pad-en-preview (U11, U12) | done (checklist HP open) | 02 | `Sources/Filebrowser/PathBarView.swift`, `PreviewPaneController.swift`, `MetadataView.swift`, `InfoPanelController.swift` |
| 05 | menu-en-acties (U14) | done (checklist HP open) | 04 | `Sources/FilebrowserCore/MenuModel.swift`, `Tests/FilebrowserCoreTests/MenuModelTests.swift`, `Sources/Filebrowser/ContextMenuBuilder.swift`, `ItemActions.swift`, `InputSheets.swift` |
| 06 | slepen-sneltoets-installatie (U15, U16, U17) | done (checklist HP open) | 03, 04, 05 | `Sources/Filebrowser/TransferActions.swift`, `FileTableView+DragDrop.swift`, `OperationCenter.swift`, `OperationPanelController.swift`, `GlobalHotkey.swift`, `SettingsWindowController.swift`, `AppDelegate.swift`, `PathBarView.swift`, `FavoritesBarView.swift`, `publish.sh`, `scripts/fb`, `docs/architecture.md`, `docs/acceptance.md` |
| 07 | vervolg: Duplicate via OperationCenter, één describe | done (checklist HP open) | 06 | `Sources/Filebrowser/ItemActions.swift`, `OperationPanelController.swift`, `OperationCenter.swift`, `BrowserWindowController.swift` |

02 en 03 mogen tegelijk. Daarna wordt het lijn: 04, 05, 06. Taak 06 raakt `PathBarView.swift` en `FavoritesBarView.swift` pas na 03 en 04, en `AppDelegate.swift` na 01.

## Niet in scope

- Alles onder "Scope Boundaries" en "Deferred to Follow-Up Work" in het plan.
- Wijzigingen aan de kern, behalve `MenuModel` (U14). Een kernwijziging die toch nodig blijkt: eerst melden.
