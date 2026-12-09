#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="build/RDP Keys.app"
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources/Source" build/module-cache
cp Info.plist "$contents/Info.plist"
xcrun swift -module-cache-path build/module-cache Tools/RenderIcon.swift "$contents/Resources/RDPKeys.icns"
cp Sources/*.swift "$contents/Resources/Source/"
xcrun swiftc -O -warnings-as-errors -target arm64-apple-macosx15.0 \
    -module-cache-path build/module-cache Sources/*.swift -o "$contents/MacOS/RDPKeys"
codesign --force --sign - --identifier local.rdpkeys.menubar "$app"
codesign --verify --strict --deep "$app"
ditto -c -k --norsrc --keepParent "$app" build/RDP-Keys-macOS-arm64.zip
