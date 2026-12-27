#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build Docs
frames=$(mktemp -d .build/showcase.XXXXXX)
trap 'rm -rf "$frames"' EXIT
minimum=$(plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)
swiftc -swift-version 5 -target "$(uname -m)-apple-macos$minimum" Sources/Core/*.swift Sources/Art/*.swift \
    Tools/Canvas.swift Tools/Showcase.swift -o .build/showcase
.build/showcase "$frames"
ffmpeg -loglevel error -y -framerate 24 -i "$frames/%04d.png" \
    -filter_complex 'split[a][b];[a]palettegen=stats_mode=full:reserve_transparent=0[palette];[b][palette]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle' \
    -loop 0 Docs/demo.gif
