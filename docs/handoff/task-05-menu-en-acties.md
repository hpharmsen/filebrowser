# Taak 05: menu-en-acties

**Doel:** U14 uit het plan: de rechtermuis-menu's uit R28-R30 en R50 met al hun acties en sneltoetsen.

**Acceptatie:** `swift test --filter MenuModelTests` groen met een rode commit vóór de implementatie; `swift build` en `swift test` groen; HP heeft de U14-scenario's afgelopen, met als belangrijkste: tijdens rename wist Cmd+Backspace tekst en gooit het file niet weg.

**Raakt:** `Sources/FilebrowserCore/MenuModel.swift`, `Tests/FilebrowserCoreTests/MenuModelTests.swift`, `Sources/Filebrowser/ContextMenuBuilder.swift`, `ItemActions.swift`, `InputSheets.swift`

**Hangt af van:** 04

**Aanpak:** `MenuModel` test-first in de kern. De acties gebruiken `FileOperations` (prullenbak, symlink, chmod, comprimeren, hernoemen), `DirectorySizer`, en voor Duplicate `CopyEngine` met `CopyNaming.duplicate`. Get info hergebruikt `MetadataView` uit taak 04. Eject en WezTerm (`/Applications/WezTerm.app`) via `NSWorkspace` in `ItemActions`.

**Rapporteer terug:** gewijzigde files, de rode en groene testuitslag, de checklist voor HP, blokkades
