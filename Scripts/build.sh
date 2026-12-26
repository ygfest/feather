#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
bin="$(swift build -c release --show-bin-path)"
contents="dist/Feather.app/Contents"
icons=".build/Feather.iconset"
mkdir -p "$contents/MacOS" "$contents/Resources" "$icons"
swiftc -parse-as-library Sources/Feather/Mark.swift Scripts/Icon.swift -o .build/icon
.build/icon "$icons"
iconutil -c icns "$icons" -o "$contents/Resources/Feather.icns"
cp Scripts/Info.plist "$contents/"
cp THIRD_PARTY.txt "$contents/Resources/"
cp "$bin/Feather" "$contents/MacOS/"
codesign --force --sign - dist/Feather.app
codesign --verify --strict dist/Feather.app
echo "Built $PWD/dist/Feather.app"
