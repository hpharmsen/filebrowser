# Taak 02: toetsroute

**Doel:** U19 uit het plan: elke toets en elk menucommando bereikt `BrowserState` langs één route (KTD20).

**Acceptatie:** `swift build` en `swift test` groen; `git diff` raakt `FileTableView.swift` niet; HP heeft de U19-scenario's afgelopen, als eerste Option+E gevolgd door `e` (geeft `é` in het filter).

**Raakt:** `Sources/Filebrowser/FileTableView+Keyboard.swift`

**Hangt af van:** 01

**Aanpak:** Begin met de proef op samengestelde tekens via het tekstinvoerprotocol van AppKit. Lukt die niet: stop en meld het (stop condition in het plan). De herhaalvlag van een toets gaat mee als `repeated:` naar `BrowserState`.

**Rapporteer terug:** gewijzigde files, uitkomst van de proef met `é`, de checklist voor HP, blokkades
