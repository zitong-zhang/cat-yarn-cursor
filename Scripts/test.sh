#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
swiftc -swift-version 5 -target "$(uname -m)-apple-macos13.0" -warnings-as-errors \
    Sources/Core/*.swift Sources/Art/*.swift Tests/LogicTests.swift -o .build/logic-tests
.build/logic-tests
swiftc -swift-version 5 -target "$(uname -m)-apple-macos13.0" -warnings-as-errors \
    -typecheck Sources/Core/*.swift Sources/Art/*.swift Sources/Desktop/*.swift Sources/main.swift
swiftc -swift-version 5 -target "$(uname -m)-apple-macos13.0" -warnings-as-errors \
    Sources/Core/*.swift Sources/Art/*.swift Sources/Desktop/*.swift Tests/PanelTests.swift -o .build/panel-tests
.build/panel-tests
