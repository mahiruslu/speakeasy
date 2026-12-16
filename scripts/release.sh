#!/bin/zsh
# Builds a Developer ID signed (hardened runtime) Speakeasy.zip in dist/ and,
# when a notarytool keychain profile is given, notarizes and staples it.
#
#   NOTARY_PROFILE=speakeasy ./scripts/release.sh
#
# Env:
#   SIGN_IDENTITY   Developer ID Application identity (default: first one found)
#   NOTARY_PROFILE  notarytool keychain profile (omit to skip notarization)
set -euo pipefail

ROOT="${0:A:h:h}"
DIST="$ROOT/dist"
APP="$DIST/Speakeasy.app"
ZIP="$DIST/Speakeasy.zip"

IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk '/Developer ID Application/ {print $2; exit}')}"
[[ -n "$IDENTITY" ]] || { echo "Developer ID Application identity not found" >&2; exit 1; }

SIGN_IDENTITY="$IDENTITY" "$ROOT/scripts/make-app.sh"

rm -rf "$DIST"
mkdir -p "$DIST"
cp -R "$ROOT/build/Speakeasy.app" "$APP"

codesign --force --deep --options runtime --timestamp \
    --entitlements "$ROOT/Resources/Speakeasy.entitlements" --sign "$IDENTITY" "$APP"
codesign --verify --deep --strict "$APP"

ditto -c -k --keepParent "$APP" "$ZIP"

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$APP"
    xcrun stapler validate "$APP"
    rm -f "$ZIP"
    ditto -c -k --keepParent "$APP" "$ZIP"
else
    echo "warning: NOTARY_PROFILE not set, the zip is NOT notarized" >&2
fi

shasum -a 256 "$ZIP" | tee "$ZIP.sha256"
