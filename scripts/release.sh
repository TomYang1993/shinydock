#!/bin/bash
# Builds a SmartDock download: universal app, signed with your Developer ID, notarized by
# Apple, stapled, and packaged as dist/SmartDock-<version>.dmg (plus a .zip).
#
#   ./scripts/release.sh                 # full release
#   ./scripts/release.sh --skip-notarize # signed but not notarized (to test the build)
#
# One-time setup (see docs/RELEASING.md):
#   1. Paid Apple Developer Program membership.
#   2. A "Developer ID Application" certificate in your login keychain.
#   3. Notary credentials saved once with:
#        xcrun notarytool store-credentials SmartDock --apple-id <you> --team-id <TEAMID>
#      (it asks for an app-specific password from account.apple.com and keeps it in the
#      keychain; this script never sees it).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
BUNDLE_ID="app.smartdock.SmartDock"
PROFILE="${NOTARY_PROFILE:-SmartDock}"
DIST="$ROOT/dist"
APP="$DIST/SmartDock.app"
DMG="$DIST/SmartDock-$VERSION.dmg"
ZIP="$DIST/SmartDock-$VERSION.zip"
NOTARIZE=1
[ "${1:-}" = "--skip-notarize" ] && NOTARIZE=0

IDENTITY="${DEVELOPER_ID:-$(security find-identity -v -p codesigning 2>/dev/null \
  | sed -n 's/.*"\(Developer ID Application:[^"]*\)".*/\1/p' | head -1)}"
if [ -z "$IDENTITY" ]; then
  echo "No 'Developer ID Application' certificate found in your keychain."
  echo "Create one at developer.apple.com > Certificates (needs the paid Developer Program),"
  echo "or in Xcode > Settings > Accounts > Manage Certificates > + > Developer ID Application."
  exit 1
fi
echo "Signing with: $IDENTITY"

rm -rf "$DIST"
mkdir -p "$DIST"
"$ROOT/scripts/make-bundle.sh" release "$APP" universal

# Hardened runtime + secure timestamp are required for notarization.
codesign --force --timestamp --options runtime \
  --entitlements "$ROOT/Config/SmartDock.entitlements" \
  --identifier "$BUNDLE_ID" --sign "$IDENTITY" "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

# Disk image with the app and an Applications shortcut to drag it onto.
STAGE="$(mktemp -d)"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "SmartDock" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$STAGE"
codesign --force --timestamp --sign "$IDENTITY" "$DMG"

if [ "$NOTARIZE" = 1 ]; then
  echo "Sending to Apple for notarization (usually a few minutes)…"
  xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait
  xcrun stapler staple "$DMG"
  xcrun stapler staple "$APP"
  spctl --assess --type open --context context:primary-signature --verbose "$DMG"
  spctl --assess --type execute --verbose "$APP"
else
  echo "Skipped notarization: other Macs will warn that the app can't be checked."
fi

# A zip of the stapled app too (some people and update tools prefer it).
ditto -c -k --keepParent "$APP" "$ZIP"
shasum -a 256 "$DMG" "$ZIP"
echo "Ready: $DMG"
