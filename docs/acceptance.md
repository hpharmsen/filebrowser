# Acceptatie

Na te lopen in de geïnstalleerde app (`/Applications/Filebrowser.app`, geïnstalleerd met `./publish.sh`), niet in een build uit `.build`. Per regel de uitkomst van de laatste run.

Laatste run: 2026-11-24, door HP, niet vanuit `/Applications` maar elders getest. Versie: 0.1.0.

## Eenmalig

- [x] **Full Disk Access.** Systeeminstellingen, Privacy en beveiliging, Volledige schijftoegang: Filebrowser aanzetten. Daarna tonen Desktop, Documents, Downloads en een extern volume hun inhoud zonder toestemmingsvraag. Na een tweede `./publish.sh` staat het er nog. Uitkomst: goed.

## Acceptance Examples

- [x] **AE1** (R10). In de home directory met `Pictures/`, `proj/`, `Public/`, `Desktop/` en `Applications/`: na `p` staan er precies `Pictures/`, `proj/` en `Public/`; na `pr` alleen `proj/`. Uitkomst: goed.
- [x] **AE2** (R10). In een map met `2026-11-24-filebrowser-requirements.md` en `2026-11-20-notes.md`: na `req` begint geen naam met die tekst en toont de lijst alleen `2026-11-24-filebrowser-requirements.md`. Uitkomst: goed.
- [x] **AE3** (R8). In de home directory met `.zshrc` en `.claude/`: bij een leeg filter is geen van beide zichtbaar; na `.` staan beide in de lijst; na `.z` alleen `.zshrc`. Uitkomst: goed.
- [x] **AE4** (R16). Filter `pr` in de home directory: backspace maakt er `p` van, nog een backspace een leeg filter, de derde backspace toont `/Users`. Uitkomst: goed.
- [x] **AE5** (R14). Filter `p` toont `Pictures/`, `proj/`, `Public/` en `plan.md`: `/` opent `Pictures`. Filter `pl` toont alleen `plan.md`: `/` doet niets. Uitkomst: goed.
- [x] **AE6** (R10, R18). Focus in de lijst van een map met `alpha.txt` en `beta.txt`: `b` selecteert `beta.txt` en `alpha.txt` blijft zichtbaar. Uitkomst: goed.
- [x] **AE7** (R31). Move to Trash op `notes.md` verplaatst het direct naar de prullenbak; op `proj/` verschijnt eerst een bevestiging. Uitkomst: goed.
- [x] **AE8** (R33). Create symlink op `/Users/hp/proj/tool` met ingevuld pad `/Users/hp/bin/tool`: daarna bestaat `/Users/hp/bin/tool` als symlink naar `/Users/hp/proj/tool`. Uitkomst: goed.
- [x] **AE9** (R7). Een file van 1.234.567 bytes, gewijzigd op 3 maart 2026 om 9:05, toont `03-03-2026 09:05` en `1.206`. Uitkomst: goed.
- [x] **AE10** (R9). In `Downloads` een klik op de kolomkop van de datum en nog een klik zet het nieuwste item bovenaan; na weggaan en terugkomen staat `Downloads` nog zo gesorteerd, en de home directory nog alfabetisch. Uitkomst: goed.
- [x] **AE11** (R21). In `/Applications` met filter `saf`: Enter start Safari en `/` doet niets. Uitkomst: goed.
- [x] **AE12** (R4). In het bewerkbare pad maakt Tab van `~/pr` het pad `~/proj/` als `proj` de enige passende naam is, en van `~/P` het pad `~/P` als `Pictures` en `Public` beide passen. Uitkomst: goed.
- [x] **AE13** (R24). Focus in de lijst op `foto.jpg`: spatie opent Quick Look. Focus op het filter met `mijn`: spatie maakt het filter `mijn `. Uitkomst: goed.

## Key Flows

- [x] **F1** (R10, R14). Het window toont de home directory met een leeg filter. Typ `p`: de lijst toont `Pictures/`, `proj/` en `Public/`. Typ `r`: alleen `proj/` blijft over. Typ `/`: de app toont `proj` met een leeg filter. Typ de eerste letters van de volgende map en herhaal. Uitkomst: goed.
- [x] **F2** (R40, R42, R46). Met de bronmap open: Cmd+N, typ in het nieuwe window naar een doelmap op hetzelfde volume, sleep het item uit het eerste window naar het tweede. Het item is verplaatst. Uitkomst: goed.
- [x] **F3** (R20, R39). Item geselecteerd in de bronmap: Cmd+C, typ naar de doelmap, Cmd+Option+V. Het item staat in de doelmap en is uit de bronmap verdwenen. Cmd+[ brengt je terug naar de bronmap. Uitkomst: goed.

## Standaard bestandsweergave

Plan `docs/plans/2026-11-24-002-feature-standaard-bestandsweergave-plan.md`. Apps lezen `NSFileViewer` bij hun start: herstart de app waaruit je toont na elke omzetting.

- [ ] **AE1** (R1). Schakelaar aan, VS Code daarna gestart: "Reveal in Finder" op `~/proj/notes.md` opent een window op `~/proj` met `notes.md` geselecteerd en in beeld. Uitkomst:
- [ ] **AE2** (R2). Schakelaar aan, Filebrowser gesloten: "Show in Finder" op een download start Filebrowser met precies één window, op `~/Downloads`, met de download geselecteerd. Uitkomst:
- [ ] **AE3** (R3). Een toon-verzoek voor `~/proj/a.txt`, `~/proj/b.txt` en `~/Downloads/c.pdf` geeft twee windows: `~/proj` met `a.txt` geselecteerd en `~/Downloads` met `c.pdf` geselecteerd. Uitkomst:
- [ ] **AE4** (R5). Schakelaar uit, app daarna gestart: "Show in Finder" komt weer in Finder uit. Uitkomst:
- [ ] **Vooraan.** Andere app vooraan, Filebrowser op de achtergrond: na tonen staat Filebrowser vooraan. Uitkomst:
- [ ] **Welke kopie.** Na tonen draait alleen `/Applications/Filebrowser.app` (`pgrep -fl Filebrowser.app`), niet een kopie uit `.build` of `~/.Trash`. Uitkomst:
- [ ] **Settings.** Sluiten en opnieuw openen toont dezelfde stand. Na `defaults delete -g NSFileViewer` in Terminal toont Settings uit. Uitkomst:
- [ ] **Na installatie.** Na `./publish.sh` staat de schakelaar nog zoals hij stond. Uitkomst:
- [ ] **Openen met selectie.** `fb ~/proj/notes.md` opent `~/proj` met `notes.md` geselecteerd; `fb ~/proj` en `fb` op een pad met een spatie werken zoals voorheen. Uitkomst:
