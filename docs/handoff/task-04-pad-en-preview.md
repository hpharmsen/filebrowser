# Taak 04: pad-en-preview

**Doel:** U11 (het pad als tekst bewerken met `~` en Tab) en U12 (preview pane, Quick Look op spatie, Get info) uit het plan.

**Acceptatie:** `swift build` en `swift test` groen; HP heeft de scenario's van U11 en U12 afgelopen, inclusief "klik in de voorvertoning en typ een letter: de letter komt in het filter".

**Raakt:** `Sources/Filebrowser/PathBarView.swift`, `PreviewPaneController.swift`, `MetadataView.swift`, `InfoPanelController.swift`

**Hangt af van:** 02

**Aanpak:** Tab roept `PathCompleter(home:).complete(_:)` aan, Enter gebruikt `expand(_:)`. `complete("~")` geeft `~/`. De preview volgt `BrowserState.previewTarget`, met een debounce van 100 ms (KTD11). De gegevens komen uit `FileItem` (`modified`, `created`, `accessed`, `size`), zonder extra I/O op de main actor. Blijft `QLPreviewView` instabiel, val dan terug op `QLThumbnailGenerator` en zet dat in `docs/architecture.md`.

**Rapporteer terug:** gewijzigde files, de checklist voor HP, blokkades
