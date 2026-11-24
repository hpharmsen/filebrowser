#!/bin/zsh
# Builds .build/Filebrowser.app and signs it with the first Apple Development identity.
# Usage: scripts/build_app.sh <debug|release>
set -euo pipefail
cd "${0:A:h}/.."

config=${1:-debug}
[[ $config == debug || $config == release ]] || { echo "usage: $0 <debug|release>" >&2; exit 2; }

version=$(tr -d '[:space:]' < VERSION 2>/dev/null || true)
[[ -n $version ]] || { echo "error: VERSION is empty or missing" >&2; exit 1; }

identity=$(security find-identity -v -p codesigning | awk -F'"' '/Apple Development/ {print $2; exit}')
[[ -n $identity ]] || { echo "error: no Apple Development identity in the keychain" >&2; exit 1; }

swift build -c "$config" --product Filebrowser
bin=$(swift build -c "$config" --show-bin-path)

app=.build/Filebrowser.app
# Replace the bundle as a whole, never merge into an old one (KTD6).
[[ -e $app ]] && rm -r "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin/Filebrowser" "$app/Contents/MacOS/Filebrowser"
sed "s/__VERSION__/$version/g" Resources/Info.plist > "$app/Contents/Info.plist"
cp assets/icon.icns "$app/Contents/Resources/icon.icns"

# Liquid Glass icon (KTD18); keep the hand-made .icns, not the one actool writes.
icon_tmp=$(mktemp -d)
if xcrun actool assets/AppIcon.icon --compile "$icon_tmp" --platform macosx --minimum-deployment-target 27.0 \
    --app-icon AppIcon --output-partial-info-plist "$icon_tmp/partial.plist" > /dev/null 2>&1 \
    && [[ -f $icon_tmp/Assets.car ]]; then
    cp "$icon_tmp/Assets.car" "$app/Contents/Resources/Assets.car"
    plutil -insert CFBundleIconName -string AppIcon "$app/Contents/Info.plist"
else
    echo "warning: actool could not compile assets/AppIcon.icon; using icon.icns only" >&2
fi
rm -r "$icon_tmp"

codesign --force --sign "$identity" --identifier nl.harmsen.filebrowser "$app"
echo "built $app ($version, $config) signed by $identity"
