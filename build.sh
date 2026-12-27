#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="build/ChatGPT Bloom.app"
d="$app/Contents"
mkdir -p "$d/MacOS" "$d/Resources"
cp Info.plist "$d/"
for parent in /Applications "$HOME/Applications"; do
  icon="$parent/ChatGPT.app/Contents/Resources/electron.icns"
  if [[ -f "$icon" ]]; then
    cp "$icon" "$d/Resources/AppIcon.icns"
    plutil -insert CFBundleIconFile -string AppIcon.icns "$d/Info.plist"
    break
  fi
done
swiftc -O -module-cache-path build/cache Launch.swift -o "$d/MacOS/Bloom"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
