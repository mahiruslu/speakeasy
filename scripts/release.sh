#!/bin/zsh
# Builds a Developer ID signed (hardened runtime) Speakeasy.zip in dist/ and,
# when a notarytool keychain profile is given, notarizes and staples it.
#
#   NOTARY_PROFILE=speakeasy ./scripts/release.sh
#
# Env:
#   SIGN_IDENTITY   Developer ID Application identity (default: first one found)
#   NOTARY_PROFILE  notarytool keychain profile (local runs)
#   NOTARY_KEY_ID, NOTARY_ISSUER_ID, NOTARY_KEY_P8 (base64)  API key (CI)
#   Without either, notarization is skipped.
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

AUTH=()
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    AUTH=(--keychain-profile "$NOTARY_PROFILE")
elif [[ -n "${NOTARY_KEY_P8:-}" ]]; then
    KEY_DIR="$(mktemp -d)"
    trap 'rm -rf "$KEY_DIR"' EXIT
    echo "$NOTARY_KEY_P8" | base64 --decode > "$KEY_DIR/AuthKey.p8"
    AUTH=(--key "$KEY_DIR/AuthKey.p8" --key-id "${NOTARY_KEY_ID:?}" --issuer "${NOTARY_ISSUER_ID:?}")
fi

if (( ${#AUTH[@]} )); then
    xcrun notarytool submit "$ZIP" "${AUTH[@]}" --wait
    xcrun stapler staple "$APP"
    xcrun stapler validate "$APP"
    rm -f "$ZIP"
    ditto -c -k --keepParent "$APP" "$ZIP"
elif [[ "${REQUIRE_NOTARIZATION:-}" == 1 ]]; then
    echo "error: notarization credentials missing" >&2
    exit 1
else
    echo "warning: no notary credentials, the zip is NOT notarized" >&2
fi

(cd "$DIST" && shasum -a 256 Speakeasy.zip | tee Speakeasy.zip.sha256)
