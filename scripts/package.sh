#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
out="${DIST_DIR:-$root/dist}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
temp="$(mktemp -d "$out/.package.XXXXXX")"
trap 'rm -rf "$temp"' EXIT
CONFIGURATION=Release BRIDGE_OUTPUT_DIR="$temp" RUN_TESTS=0 bash "$root/scripts/build.sh"
app="$temp/方舟直连.app"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")"
archive="ArknightsMacBridge-$version-macos-arm64.zip"
ditto -c -k --norsrc --keepParent "$app" "$temp/$archive"
ditto -x -k "$temp/$archive" "$temp/check"
codesign --verify --deep --strict "$temp/check/方舟直连.app"
mv "$temp/$archive" "$out/$archive"
cd "$out"
shasum -a 256 "$archive" > "$archive.sha256"
cat "$archive.sha256"
