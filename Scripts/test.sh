#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
minimum=$(plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)
target="$(uname -m)-apple-macos$minimum"
swiftc -swift-version 5 -target "$target" -warnings-as-errors \
    Sources/Core/*.swift Sources/Art/*.swift Tests/LogicTests.swift -o .build/logic-tests
.build/logic-tests
for arch in arm64 x86_64; do
    swiftc -swift-version 5 -target "$arch-apple-macos$minimum" -warnings-as-errors \
        -typecheck Sources/Core/*.swift Sources/Art/*.swift Sources/Desktop/*.swift Sources/main.swift
done
swiftc -swift-version 5 -target "$target" -warnings-as-errors \
    Sources/Core/*.swift Sources/Art/*.swift Sources/Desktop/*.swift Tests/PanelTests.swift -o .build/panel-tests
.build/panel-tests
