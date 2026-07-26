#!/bin/bash
# DayGlance をビルドして ~/Applications/DayGlance.app に配置する
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="$HOME/Applications/DayGlance.app"
mkdir -p "$HOME/Applications"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/DayGlance "$APP/Contents/MacOS/DayGlance"
cp Info.plist "$APP/Contents/Info.plist"
cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
codesign --force -s - "$APP"

echo "✅ Built: $APP"
