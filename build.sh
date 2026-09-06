#!/bin/bash
# Builds QLZipList and installs it into /Applications, then registers the
# Quick Look extension. Requires xcodegen (brew install xcodegen).
set -euo pipefail
cd "$(dirname "$0")"

LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
APP=/Applications/QLZipList.app

xcodegen generate
xcodebuild -project QLZipList.xcodeproj -scheme QLZipList \
    -configuration Release -derivedDataPath .build build

killall QLZipList 2>/dev/null || true
"$LSREGISTER" -u "$APP" 2>/dev/null || true
rm -rf "$APP"
cp -R .build/Build/Products/Release/QLZipList.app /Applications/
"$LSREGISTER" -f "$APP"
# LaunchServices registers Xcode's build products too, which makes a second
# QLZipList appear in System Settings > Extensions. Drop that copy.
"$LSREGISTER" -u "$PWD/.build/Build/Products/Release/QLZipList.app" 2>/dev/null || true
open -a "$APP"

sleep 3
pluginkit -e use -i kr.typostudio.QLZipList.Preview
pluginkit -m -i kr.typostudio.QLZipList.Preview
