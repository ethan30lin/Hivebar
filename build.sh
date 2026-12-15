#!/bin/bash
# Build a standalone bundle. No keychain changes or credentials required.
set -euo pipefail
cd "$(dirname "$0")"
arch="${ARCH:-arm64}"
mode="${CONFIGURATION:-release}"
identity="${SIGN_IDENTITY:--}"
case "$arch" in arm64|x86_64) ;; *) printf 'Unsupported ARCH\n' >&2; exit 1;; esac
case "$mode" in debug|release) ;; *) printf 'Unsupported CONFIGURATION\n' >&2; exit 1;; esac
args=(--arch "$arch" -c "$mode" --product Hivebar)
/usr/bin/swift build "${args[@]}"
bin="$(/usr/bin/swift build "${args[@]}" --show-bin-path)/Hivebar"
mkdir -p build
tmp="$(mktemp -d build/.stage.XXXXXX)"
trap 'rm -rf "$tmp"' EXIT
app="$tmp/Hivebar.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
cp "$bin" "$app/Contents/MacOS/Hivebar"
cp Support/Info.plist "$app/Contents/Info.plist"
cp LICENSE "$app/Contents/Resources/LICENSE"
cp Support/AppIcon.icns "$app/Contents/Resources/"
printf 'APPL????' > "$app/Contents/PkgInfo"
/usr/bin/plutil -lint "$app/Contents/Info.plist"
/usr/bin/codesign --force --sign "$identity" "$app"
/usr/bin/codesign --verify --strict "$app"
if [[ -e build/Hivebar.app || -L build/Hivebar.app ]]; then
    [[ ! -L build/Hivebar.app && -f build/Hivebar.app/Contents/Info.plist && $(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' build/Hivebar.app/Contents/Info.plist) == dev.ethan.hivebar ]] || exit 1
    mv build/Hivebar.app "$tmp/previous.app"
fi
mv "$app" build/Hivebar.app
printf 'Built build/Hivebar.app (%s, %s)\n' "$arch" "$mode"
