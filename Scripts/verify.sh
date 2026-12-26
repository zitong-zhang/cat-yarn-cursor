#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
name="YarnCat-$version-universal"
temp=$(mktemp -d "${TMPDIR:-/tmp}/YarnCat-check.XXXXXX")
mounted=0
cleanup() {
    if [[ "$mounted" == 1 ]]; then
        hdiutil detach "$temp/volume" || return 1
    fi
    rm -rf "$temp"
}
trap cleanup EXIT
(cd dist && shasum -a 256 -c SHA256SUMS.txt)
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
