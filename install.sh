#!/bin/bash
# Refuse to replace other apps or a running instance. Stage on the target volume.
set -euo pipefail
cd "$(dirname "$0")"
src=build/Hivebar.app
base="${INSTALL_DIR:-/Applications}"
dest="$base/Hivebar.app"
check_app() {
    [[ ! -L "$1" && -f "$1/Contents/Info.plist" && $(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$1/Contents/Info.plist") == dev.ethan.hivebar ]]
}
check_app "$src" || { printf 'Run ./build.sh first.\n' >&2; exit 1; }
[[ -d "$base" && -w "$base" ]] || { printf 'Choose an existing writable INSTALL_DIR.\n' >&2; exit 1; }
if pgrep -x Hivebar >/dev/null; then printf 'Quit Hivebar before installing.\n' >&2; exit 1; fi
if [[ -e "$dest" || -L "$dest" ]]; then
    check_app "$dest" || { printf 'Not replacing an unrelated app or symlink.\n' >&2; exit 1; }
    [[ ${1:-} == --replace ]] || { printf 'Already installed. Use ./install.sh --replace to update.\n' >&2; exit 1; }
fi
tmp="$(mktemp -d "$base/.hivebar.XXXXXX")"
trap 'if [[ ! -e "$tmp/previous.app" ]]; then rm -rf "$tmp"; fi' EXIT
/usr/bin/ditto "$src" "$tmp/Hivebar.app"
/usr/bin/codesign --verify --strict "$tmp/Hivebar.app"
if [[ -e "$dest" ]]; then mv "$dest" "$tmp/previous.app"; fi
if ! mv "$tmp/Hivebar.app" "$dest"; then
    if [[ -e "$tmp/previous.app" ]]; then mv "$tmp/previous.app" "$dest"; fi
    exit 1
fi
if [[ -e "$tmp/previous.app" ]]; then rm -rf "$tmp/previous.app"; fi
printf 'Installed %s. Launch it from Finder.\n' "$dest"
