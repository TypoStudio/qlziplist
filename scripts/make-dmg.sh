#!/bin/bash
# Builds a distributable DMG at build/QLZipList-<version>.dmg.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(grep -E '^ +MARKETING_VERSION:' project.yml | head -1 | tr -d ' "' | cut -d: -f2)
APP=.build/Build/Products/Release/QLZipList.app
DMG="build/QLZipList-${VERSION}.dmg"

xcodegen generate
xcodebuild -project QLZipList.xcodeproj -scheme QLZipList \
    -configuration Release -derivedDataPath .build build

STAGE="$(mktemp -d)/QLZipList"
mkdir -p "$STAGE" build
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "$DMG"
hdiutil create -volname "QLZipList" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null

echo "✅ $DMG"
shasum -a 256 "$DMG"
