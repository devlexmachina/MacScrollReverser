#!/usr/bin/env bash
# Builds a universal (Apple silicon + Intel) ScrollReverser.app and a zip of it
# into the build/ folder at the project root.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_NAME="ScrollReverser"
BUILD_DIR="$ROOT_DIR/build"
APP_DIR="$BUILD_DIR/$APP_NAME.app"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"   # "-" = ad-hoc; set to a Developer ID to sign properly

cd "$ROOT_DIR"

echo "==> Compiling (release, arm64 + x86_64)"
swift build -c release --arch arm64 --arch x86_64
BIN_DIR="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)"

echo "==> Assembling $APP_NAME.app"
if [[ -e "$APP_DIR" ]]; then
    echo "error: $APP_DIR already exists. Move it away (or remove it yourself) and re-run." >&2
    exit 1
fi
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$BIN_DIR/$APP_NAME" "$APP_DIR/Contents/MacOS/$APP_NAME"
cp "$ROOT_DIR/Resources/Info.plist" "$APP_DIR/Contents/Info.plist"
if [[ -f "$ROOT_DIR/Resources/AppIcon.icns" ]]; then
    cp "$ROOT_DIR/Resources/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
fi

echo "==> Signing (identity: $SIGN_IDENTITY)"
# Ad-hoc signatures can't be timestamped; Developer ID ones must be (notarization).
TIMESTAMP_FLAG="--timestamp"
if [[ "$SIGN_IDENTITY" == "-" ]]; then TIMESTAMP_FLAG="--timestamp=none"; fi
codesign --force --options runtime "$TIMESTAMP_FLAG" --sign "$SIGN_IDENTITY" "$APP_DIR"
codesign --verify --strict "$APP_DIR"

echo "==> Zipping"
ZIP_PATH="$BUILD_DIR/$APP_NAME.zip"
if [[ -e "$ZIP_PATH" ]]; then
    echo "error: $ZIP_PATH already exists. Move it away and re-run." >&2
    exit 1
fi
ditto -c -k --keepParent "$APP_DIR" "$ZIP_PATH"

echo "Done:"
echo "  $APP_DIR"
echo "  $ZIP_PATH"
