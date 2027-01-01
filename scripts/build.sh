#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="dist/Mac Awake.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" .build/module-cache
cp Resources/Info.plist "$app/Contents/Info.plist"
mkdir -p .build/MacAwake.iconset
xcrun swift -module-cache-path "$PWD/.build/module-cache" scripts/icon.swift .build/MacAwake.iconset "$app/Contents/Resources/MacAwake.icns"
arch="$(uname -m)"
xcrun swiftc -swift-version 5 -O -target "$arch-apple-macos13.0" \
  -module-cache-path "$PWD/.build/module-cache" \
  -framework AppKit -framework IOKit Sources/main.swift -o "$app/Contents/MacOS/MacAwake"
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Built: $app"
