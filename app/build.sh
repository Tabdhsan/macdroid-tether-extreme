#!/bin/bash
# Build the menu bar app. --install also copies it to /Applications and opens it.
# SIGN_IDENTITY picks a signing certificate; the default is ad-hoc.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

APP=build/MacDroid.app
rm -rf build && mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/"
cp AppIcon.icns "$APP/Contents/Resources/"
xcrun swiftc -O -swift-version 5 -parse-as-library -target arm64-apple-macosx14.0 \
  -o "$APP/Contents/MacOS/MacDroid" Sources/*.swift
codesign --force --options runtime --sign "${SIGN_IDENTITY:--}" "$APP"
echo "✓ built app/$APP"

if [ "${1:-}" = --install ]; then
  pkill -x MacDroid || true
  rm -rf /Applications/MacDroid.app
  cp -R "$APP" /Applications/
  open /Applications/MacDroid.app
  echo "✓ installed /Applications/MacDroid.app"
fi
