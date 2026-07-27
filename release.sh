#!/bin/bash
# 配布用のユニバーサル(arm64+x86_64)ビルドを作り、zipに固める
# 使い方: ./release.sh 1.0.0  →  dist/Ima-1.0.0.zip と sha256 を出力
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:?usage: ./release.sh <version>}"

swift build -c release --arch arm64 --arch x86_64

DIST="dist"
APP="$DIST/Ima.app"
rm -rf "$DIST"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/apple/Products/Release/Ima "$APP/Contents/MacOS/Ima"
cp Info.plist "$APP/Contents/Info.plist"
cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
codesign --force -s - "$APP"

ZIP="$DIST/Ima-$VERSION.zip"
ditto -c -k --keepParent "$APP" "$ZIP"
echo "✅ $ZIP"
shasum -a 256 "$ZIP"
