# Filebrowser

Vervanging van de Mac Finder. Native Swift app.

## Indeling
Bovenaan staat het filepad van de geselecteerde folder. Verschillende onderdelen van dit filepad zijn klikbaar om naar een parent folder te springen. Het hele pad is editbaar.
Daaronder is de pane met de files/folders met daarnaast een preview pane.

## File/folder pane
Directories bovenaan. Daaronder files. Op alfabetische volgorde.
Per file naam (incl extensie), last modified date (dd-mm-yyyy HH:MM), file size (in KB met . als 1000-separator). Directories krijgen een / achter de naam. Symlinks een @.

## Navigatie
Hij opent in mijn home directory. Als ik een toets indruk, dan filtert hij de getoonde files en directories. Dus als ik bijvoorbeeld de P indruk, dan telt hij alleen nog Pictures, proj en Public. Doet zich vervolgens de R in, an staat er alleen nog proj. '/' springt naar die folder. De user kan dan door typen met de eerste letters van die folder. Enter opent de bovenste file of folder uit de huidige selectie. Backspace haalt een letter weg tijdens het filteren en toont dus weer meer items. Backspace vanuit de home folder gaat een niveau omhoog. Dus naar /Users.
Pijl naar beneden gaat naar de file/folder pane en selecteert het eerste getoonde item. 

## Look and feel
Zoals de moderne Finder van Mac, maar dan dus ook met Liquid Glass, eigenlijk volgens de systeemvereiste. 

## Rechtermuis-menu
Rechtermuis op directorynaam of leeg vlak in de view van een directory:
- New folder
- New file
- Get directory size
- Create symlink
- Move to Trash (met bevestiging)
Rechtermuis op een file:
- Open in Preview
- Open with
- Get info
- Chmod (geeft edit veld waarin je dingen als +x, u+x of 667 kan invullen)
- Create symlink
- Move to Trash (zonder bevestiging)

## Dingen uit Finder om mee te nemen 
F2 voor rename

## Preview pane
Zoals in Finder.