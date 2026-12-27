#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
APP="dist/YarnCat.app"
BUILD=".build"
ICON="$BUILD/YarnCat.iconset"
mkdir -p "$ICON" dist
ARCHS=${ARCHS:-"arm64 x86_64"}
SDK=$(xcrun --sdk macosx --show-sdk-path)
HOST=$(uname -m)
minimum=$(plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)
flags=(-swift-version 5 -sdk "$SDK" -warnings-as-errors)
sources=(Sources/Core/*.swift Sources/Art/*.swift Sources/Desktop/*.swift Sources/main.swift)
if [[ ! -f "$BUILD/YarnCat.icns" ]] || find Sources/Art Sources/Core Tools/{Icon,Canvas}.swift Resources/Info.plist -newer "$BUILD/YarnCat.icns" | grep -q .; then
    xcrun swiftc "${flags[@]}" -target "$HOST-apple-macos$minimum" Sources/Core/*.swift Sources/Art/*.swift Tools/{Icon,Canvas}.swift -o "$BUILD/icon-tool"
    "$BUILD/icon-tool" "$ICON"
    iconutil -c icns "$ICON" -o "$BUILD/YarnCat.icns"
fi
bins=()
for arch in $ARCHS; do
    case "$arch" in arm64|x86_64) ;; *) echo "Unknown architecture $arch" >&2; exit 1;; esac
    echo "Building YarnCat for $arch, macOS $minimum+"
    bin="$BUILD/YarnCat-$arch"
    xcrun swiftc "${flags[@]}" -target "$arch-apple-macos$minimum" -module-name YarnCat \
        -O -whole-module-optimization "${sources[@]}" -o "$bin"
    bins+=("$bin")
done
STAGE="$BUILD/YarnCat.app"
rm -rf "$STAGE"
mkdir -p "$STAGE/Contents/"{MacOS,Resources}
cp Resources/Info.plist "$STAGE/Contents/"
cp "$BUILD/YarnCat.icns" "$STAGE/Contents/Resources/"
lipo -create "${bins[@]}" -output "$STAGE/Contents/MacOS/YarnCat"
plutil -lint "$STAGE/Contents/Info.plist"
codesign --force --options runtime --sign "${IDENTITY:--}" "$STAGE"
codesign --verify --deep --strict --verbose=2 "$STAGE"
lipo -archs "$STAGE/Contents/MacOS/YarnCat"
rm -rf "$APP"
mv "$STAGE" "$APP"
echo "$PWD/$APP"
