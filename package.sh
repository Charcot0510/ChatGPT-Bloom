#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
name="ChatGPT-Bloom-$version-macOS-universal.zip"
root=$(mktemp -d "$PWD/build-release.XXXXXXXX")
app="$root/ChatGPT Bloom.app"
d="$app/Contents"
mkdir -p build/cache "$d/MacOS" "$d/Resources" dist
cp Info.plist "$d/"
swift -module-cache-path build/cache Artwork/Icon.swift "$d/Resources/Bloom.icns"
plutil -insert CFBundleIconFile -string Bloom.icns "$d/Info.plist"
plutil -insert LSMinimumSystemVersion -string 14.0 "$d/Info.plist"
for cpu in arm64 x86_64; do
  swiftc -swift-version 5 -O -target "$cpu-apple-macosx14.0" -module-cache-path build/cache Launch.swift -o "$root/$cpu"
done
lipo -create "$root/arm64" "$root/x86_64" -output "$d/MacOS/Bloom"
for cpu in arm64 x86_64; do lipo -archs "$d/MacOS/Bloom" | grep -qw "$cpu"; done
codesign --force --sign - "$app"
codesign --verify --strict --all-architectures "$app"
ditto -c -k --keepParent --norsrc --noextattr "$app" "dist/$name"
ditto -x -k "dist/$name" "$root/test"
codesign --verify --strict --all-architectures "$root/test/ChatGPT Bloom.app"
(cd dist && shasum -a 256 "$name" > "$name.sha256")
