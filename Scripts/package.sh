#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
APP=dist/YarnCat.app
VERSION=$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")
minimum=$(plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)
cmp Resources/Info.plist "$APP/Contents/Info.plist" || { echo 'Rebuild YarnCat before packaging.' >&2; exit 1; }
NAME="YarnCat-$VERSION-universal"
DMGBUILD=${DMGBUILD:-.build/pack-tools/bin/dmgbuild}
if [[ ! -x "$DMGBUILD" ]]; then
    echo "Set DMGBUILD to the dmgbuild executable or install dmgbuild in .build/pack-tools." >&2
    exit 1
fi
lipo "$APP/Contents/MacOS/YarnCat" -verify_arch arm64 x86_64
codesign --verify --strict --deep "$APP"
swiftc -swift-version 5 -target "$(uname -m)-apple-macos$minimum" Sources/Core/*.swift Sources/Art/*.swift \
    Tools/Canvas.swift Tools/Installer.swift -o .build/installer-art
.build/installer-art
ditto -c -k --keepParent --norsrc "$APP" ".build/$NAME.zip"
"$DMGBUILD" -s Scripts/dmg-settings.py "YarnCat" ".build/$NAME.dmg"
mv ".build/$NAME.zip" ".build/$NAME.dmg" dist/
(cd dist && shasum -a 256 "$NAME.dmg" "$NAME.zip" > SHA256SUMS.txt && shasum -a 256 -c SHA256SUMS.txt)
