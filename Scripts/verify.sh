#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
name="YarnCat-$version-universal"
minimum=$(plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)
if [[ "$minimum" != 12.0 ]]; then
    echo "Expected macOS 12.0 in Info.plist, got $minimum." >&2
    exit 1
fi
cmp Resources/Info.plist dist/YarnCat.app/Contents/Info.plist
binary=dist/YarnCat.app/Contents/MacOS/YarnCat
for arch in arm64 x86_64; do
    minos=$(xcrun vtool -arch "$arch" -show-build "$binary" | awk '$1 == "minos" {print $2}')
    if [[ "$minos" != "$minimum" ]]; then
        echo "Expected $arch macOS $minimum, got $minos." >&2
        exit 1
    fi
    # Monterey has ServiceManagement but no SMAppService class. A strong
    # reference would break launch before the runtime availability check.
    xcrun nm -arch "$arch" -um "$binary" | awk '
        /SMAppService/ && !/weak external/ { print "Unexpected required import:", $0; failed = 1 }
        END { exit failed }
    '
    echo "Verified $arch macOS $minos and optional login service."
done
temp=$(mktemp -d "${TMPDIR:-/tmp}/YarnCat-check.XXXXXX")
mounted=0
cleanup() {
    if [[ "$mounted" == 1 ]]; then
        hdiutil detach "$temp/volume" || return 1
    fi
    rm -rf "$temp"
}
trap cleanup EXIT
(cd dist && shasum -a 256 "$name.dmg" "$name.zip" | cmp - SHA256SUMS.txt)
ditto -x -k "dist/$name.zip" "$temp/unpacked"
hdiutil verify "dist/$name.dmg"
mkdir -p "$temp/volume"
hdiutil attach -readonly -nobrowse -noautoopen -mountpoint "$temp/volume" "dist/$name.dmg"
mounted=1
test "$(readlink "$temp/volume/Applications")" = "/Applications"
test -f "$temp/volume/.DS_Store"
ditto "$temp/volume/YarnCat.app" "$temp/copied/YarnCat.app"
for folder in dist "$temp/unpacked" "$temp/volume" "$temp/copied"; do
    app="$folder/YarnCat.app"
    codesign --verify --all-architectures --deep --strict --verbose=2 "$app"
    lipo "$app/Contents/MacOS/YarnCat" -verify_arch arm64 x86_64
    diff -rq "dist/YarnCat.app" "$app"
done
echo 'Verified both architectures and identical signed apps in the ZIP, on the DMG and after copying.'
