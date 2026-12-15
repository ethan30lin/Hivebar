#!/bin/bash
# Produce an ad-hoc signed beta without importing any identities.
set -euo pipefail
cd "$(dirname "$0")"
version=$(/usr/libexec/PlistBuddy -c 'Print :HivebarVersion' Support/Info.plist)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-z]+\.[0-9]+)?$ ]] || exit 1
name="Hivebar-$version-arm64"
ARCH=arm64 CONFIGURATION=release SIGN_IDENTITY=- ./build.sh
mkdir -p dist
tmp="$(mktemp -d dist/.stage.XXXXXX)"
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/image"
/usr/bin/ditto --norsrc --noextattr build/Hivebar.app "$tmp/image/Hivebar.app"
/usr/bin/codesign --verify --strict "$tmp/image/Hivebar.app"
/usr/bin/ditto -c -k --norsrc --noextattr --keepParent "$tmp/image/Hivebar.app" "$tmp/$name.zip"
ln -s /Applications "$tmp/image/Applications"
/usr/bin/hdiutil create -quiet -volname Hivebar -srcfolder "$tmp/image" -format UDZO "$tmp/$name.dmg"
/usr/bin/hdiutil verify -quiet "$tmp/$name.dmg"
mv "$tmp/$name.dmg" "$tmp/$name.zip" dist/
(cd dist && shasum -a 256 "$name.dmg" "$name.zip" > SHA256SUMS.txt && shasum -a 256 -c SHA256SUMS.txt)
