#!/bin/zsh
# Tests, bumps VERSION, builds release and installs /Applications/Filebrowser.app plus ~/.local/bin/fb (U17, KTD6).
# A failing test or an empty VERSION stops before anything changes; a later failure restores VERSION.
set -euo pipefail
cd "${0:A:h}"

app=/Applications/Filebrowser.app
version=$(tr -d '[:space:]' < VERSION 2>/dev/null || true)
[[ -n $version ]] || { echo "error: VERSION is empty or missing" >&2; exit 1; }
security find-identity -v -p codesigning | grep -q "Apple Development" \
    || { echo "error: no Apple Development identity in the keychain" >&2; exit 1; }

swift test

parts=(${(s:.:)version})
next="${parts[1]}.${parts[2]}.$(( parts[3] + 1 ))"
echo "$next" > VERSION
trap 'echo "$version" > VERSION; echo "error: publish failed, VERSION restored to $version" >&2' ERR

scripts/build_app.sh release

# Quit only the installed copy, never a development build with the same bundle ID.
if pkill -f "^$app/Contents/MacOS/Filebrowser"; then
    while pgrep -f "^$app/Contents/MacOS/Filebrowser" > /dev/null; do sleep 0.2; done
fi
# Replace the bundle as a whole, never merge into the old one (KTD6).
if [[ -e $app ]]; then trash "$app"; fi
mv .build/Filebrowser.app "$app"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$app"
mkdir -p ~/.local/bin
install -m 755 scripts/fb ~/.local/bin/fb
trap - ERR

codesign --verify --strict "$app"
installed=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
[[ $installed == "$next" ]] || { echo "error: installed version is $installed, expected $next" >&2; exit 1; }
echo "installed $app $installed and ~/.local/bin/fb"
