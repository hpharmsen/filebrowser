# Filebrowser

A native macOS app that replaces Finder for everyday navigation. You get to the right folder in a few keystrokes and do the common file operations there.

## What it does

- **Type to filter.** Typing narrows the list of the folder you are in. `/` dives into the top folder.
- **Editable path bar.** Click any part of the path to jump there, or edit the path as text. `~` is your home folder and Tab completes names.
- **Favorites bar** above the list for the folders you use most.
- **Preview pane** next to the list.
- **File operations** under right-click, keyboard shortcuts and drag and drop: copy, move, rename, duplicate, trash, compress, create symlink, change permissions.
- **Hidden files** only show up when the filter starts with a dot.
- **Global hotkey** to bring the app to the front.
- **Default file viewer.** A switch in Settings makes "Show in Finder" in other apps open Filebrowser instead.
- **`fb` command** that opens a window on the given path, or on the current directory.

## Requirements

- macOS 27
- Swift 6.4
- An Apple Development signing identity in your keychain. The build scripts sign the app with it.

## Build and run

```sh
./runlocal.sh    # build a debug version and open it
swift test       # run the tests
./publish.sh     # test, bump VERSION, install to /Applications and install fb in ~/.local/bin
```

## How the code is organised

One Swift package with two targets:

- `FilebrowserCore` holds all the logic and has no AppKit dependency.
- `Filebrowser` is the AppKit layer on top: it only draws and passes input on.

There are no external dependencies. The design notes in `docs/` are in Dutch; start with `docs/architecture.md`.

## License

MIT, see [LICENSE](LICENSE).
