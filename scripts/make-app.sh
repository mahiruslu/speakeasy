#!/bin/zsh
set -euo pipefail

ROOT="${0:A:h:h}"
PRODUCT="Dictation"
PLIST="$ROOT/Resources/Info.plist"
DISPLAY_NAME="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$PLIST")"
BUILD_DIR="$ROOT/build"
APP="$BUILD_DIR/$DISPLAY_NAME.app"
INSTALL_DIR="$HOME/Applications"

cd "$ROOT"
xcrun swift build -c release --product "$PRODUCT"
BIN_DIR="$(xcrun swift build -c release --show-bin-path)"

rm -rf "$BUILD_DIR"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/$PRODUCT" "$APP/Contents/MacOS/$PRODUCT"
cp "$PLIST" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
cp -R "$ROOT"/Resources/*.lproj "$APP/Contents/Resources/"
for bundle in "$BIN_DIR"/*.bundle(N); do
    cp -R "$bundle" "$APP/Contents/Resources/"
done

IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk '/Apple Development/ {print $2; exit}')}"
codesign --force --deep --sign "${IDENTITY:--}" "$APP"
codesign --verify --deep --strict "$APP"
echo "imza: ${IDENTITY:-ad-hoc}"

if [[ "${1:-}" == "--install" ]]; then
    mkdir -p "$INSTALL_DIR"
    rm -rf "$INSTALL_DIR/$DISPLAY_NAME.app"
    cp -R "$APP" "$INSTALL_DIR/$DISPLAY_NAME.app"
    echo "kuruldu: $INSTALL_DIR/$DISPLAY_NAME.app"
fi
