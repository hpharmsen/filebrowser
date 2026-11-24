# Taak 01: window-en-haakjes

**Doel:** U10 uit het plan: een met de muis bedienbaar window (lijst, padbalk als weergave, sortering, meekijken, meerdere windows) plus alle haakjes waar latere units op inhaken.

**Acceptatie:** `swift build` zonder concurrency-waarschuwingen; `swift test` groen; `./runlocal.sh` start de bundel; elk haakje uit stap 6 van U10 heeft een aanroep in `BrowserWindowController.swift`, `FileTableView.swift` of `MainMenu.swift`; HP heeft de checklist met de U10-scenario's afgelopen.

**Raakt:** `Sources/Filebrowser/AppDelegate.swift`, `MainMenu.swift`, `BrowserWindowController.swift`, `FileTableView.swift`, `PathBarView.swift`, en als stub `FileTableView+Keyboard.swift`, `FileTableView+DragDrop.swift`, `FavoritesBarView.swift`, `PreviewPaneController.swift`, `ItemActions.swift`, `ContextMenuBuilder.swift`, `TransferActions.swift`, `OperationCenter.swift`

**Hangt af van:** geen

**Aanpak:** Volg U10 in het plan en de API-valkuilen in `context.md`. `AppDelegate` heeft nu een tijdelijk `minimalMenu()`; vervang dat door `MainMenu`. Na deze taak wijzigt geen enkele taak nog `BrowserWindowController.swift`, `FileTableView.swift` of `MainMenu.swift`, dus leg alle haakjes nu aan. Logica die zonder UI te testen is hoort in de kern, met test-first.

**Rapporteer terug:** gewijzigde files, build- en testuitslag, de checklist voor HP, blokkades
