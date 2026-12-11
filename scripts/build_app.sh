#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

APP_NAME="KeepActive"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/${APP_NAME}.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "1. Generating app icon and sound assets..."
swift "$ROOT_DIR/scripts/generate_assets.swift"
iconutil -c icns "$ROOT_DIR/Support/AppIcon.iconset" -o "$ROOT_DIR/Support/AppIcon.icns"

if [[ -x "$HOME/.venvs/global/bin/python" ]]; then
  "$HOME/.venvs/global/bin/python" "$ROOT_DIR/scripts/generate_sounds.py"
fi

echo "2. Building release binary with SwiftPM..."
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/${APP_NAME}"
if [[ ! -f "$BIN_PATH" ]]; then
  echo "Error: compiled binary not found at $BIN_PATH" >&2
  exit 1
fi

echo "3. Assembling ${APP_NAME}.app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR/Sounds"

cp "$BIN_PATH" "$MACOS_DIR/${APP_NAME}"
chmod +x "$MACOS_DIR/${APP_NAME}"

cp "$ROOT_DIR/Support/Info.plist" "$CONTENTS_DIR/Info.plist"
printf "APPL????" > "$CONTENTS_DIR/PkgInfo"
cp "$ROOT_DIR/Support/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
cp "$ROOT_DIR/Sources/KeepActive/Resources/Sounds/"*.wav "$RESOURCES_DIR/Sounds/"

echo "4. Signing bundle (ad-hoc, App Sandbox disabled)..."
codesign --force --deep --sign - \
  --entitlements "$ROOT_DIR/Support/KeepActive.entitlements" \
  "$APP_BUNDLE"

echo "Done! Bundle created at: $APP_BUNDLE"
