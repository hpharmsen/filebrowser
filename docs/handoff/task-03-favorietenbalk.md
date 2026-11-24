# Taak 03: favorietenbalk

**Doel:** U13 uit het plan: favoriete mappen tonen, aanklikken en verwijderen, in alle windows tegelijk.

**Acceptatie:** `swift build` en `swift test` groen; HP heeft de U13-scenario's afgelopen, met favorieten vooraf gezet via `defaults write nl.harmsen.filebrowser favorites -array /Users/hp/proj /Users/hp/Downloads`.

**Raakt:** `Sources/Filebrowser/FavoritesBarView.swift`

**Hangt af van:** 01

**Aanpak:** Gevoed door `SettingsStore` en bijgewerkt op `SettingsStore.didChange` met soort `favorites` (zie `context.md`). Controleer in `SettingsStore.swift` de werkelijke sleutelnaam voordat je de `defaults write` in de checklist zet. Toevoegen via het menu zit in taak 05, toevoegen door slepen in taak 06.

**Rapporteer terug:** gewijzigde files, de checklist voor HP, blokkades
