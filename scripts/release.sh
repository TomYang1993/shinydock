#!/bin/bash
# Builds a SmartDock download: universal app, signed with your Developer ID, notarized by
# Apple, stapled, and packaged as dist/SmartDock-<version>.dmg (plus a .zip).
#
#   ./scripts/release.sh                 # full release
#   ./scripts/release.sh --skip-notarize # signed but not notarized (to test the build)
#   ./scripts/release.sh --adhoc         # no Developer ID: ad-hoc signed, not notarized.
#                                        # Works, but people must allow it once in
#                                        # System Settings > Privacy & Security > Open Anyway.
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
ADHOC=0
[ "${1:-}" = "--skip-notarize" ] && NOTARIZE=0
[ "${1:-}" = "--adhoc" ] && { NOTARIZE=0; ADHOC=1; }

if [ "$ADHOC" = 1 ]; then
  IDENTITY="-"
  TIMESTAMP=()
  echo "Ad-hoc signing (no Developer ID): first open needs Privacy & Security > Open Anyway."
else
TIMESTAMP=(--timestamp)
IDENTITY="${DEVELOPER_ID:-$(security find-identity -v -p codesigning 2>/dev/null \
  | sed -n 's/.*"\(Developer ID Application:[^"]*\)".*/\1/p' | head -1)}"
if [ -z "$IDENTITY" ]; then
  echo "No 'Developer ID Application' certificate found in your keychain."
  echo "Create one at developer.apple.com > Certificates (needs the paid Developer Program),"
  echo "or in Xcode > Settings > Accounts > Manage Certificates > + > Developer ID Application."
  exit 1
fi
echo "Signing with: $IDENTITY"
fi

rm -rf "$DIST"
mkdir -p "$DIST"
"$ROOT/scripts/make-bundle.sh" release "$APP" universal

# Hardened runtime + secure timestamp are required for notarization.
"$ROOT/scripts/sign-sparkle.sh" "$APP" "$IDENTITY" ${TIMESTAMP[@]+"${TIMESTAMP[@]}"}
codesign --force ${TIMESTAMP[@]+"${TIMESTAMP[@]}"} --options runtime \
  --entitlements "$ROOT/Config/SmartDock.entitlements" \
  --identifier "$BUNDLE_ID" --sign "$IDENTITY" "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

# Disk image with the styled install window: background art, the app and an
# Applications shortcut at set spots (design/dmg-window/). Built with dmgbuild,
# which is installed once into a private Python environment.
DMGBUILD_ENV="$HOME/Library/Caches/SmartDock-release/dmgbuild"
if [ ! -x "$DMGBUILD_ENV/bin/dmgbuild" ]; then
  echo "Installing dmgbuild (one time)…"
  python3 -m venv "$DMGBUILD_ENV"
  "$DMGBUILD_ENV/bin/pip" install --quiet dmgbuild
fi
"$DMGBUILD_ENV/bin/dmgbuild" -s "$ROOT/scripts/dmg-settings.py" \
  -D app="$APP" -D root="$ROOT" "SmartDock" "$DMG"
[ "$ADHOC" = 1 ] || codesign --force --timestamp --sign "$IDENTITY" "$DMG"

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

# Appcast entry for in-app updates (notarized releases only). The zip is signed with the
# EdDSA key in your login keychain; the entry goes into the landing site's appcast.xml,
# which you commit and push after uploading the GitHub release.
if [ "$NOTARIZE" = 1 ]; then
  APPCAST="${APPCAST:-$ROOT/../smartdock-site/appcast.xml}"
  SIGN_UPDATE="$(find "$ROOT/.build/artifacts" -path '*/Sparkle/bin/sign_update' | head -1)"
  BUILD="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist")"
  python3 "$ROOT/scripts/appcast.py" "$APPCAST" "$VERSION" "$BUILD" \
    "https://github.com/TomYang1993/smartdock/releases/download/v$VERSION/$(basename "$ZIP")" \
    "$("$SIGN_UPDATE" "$ZIP")"
  echo "Updated $APPCAST (commit and push it after the GitHub release is up)"
fi
echo "Ready: $DMG"
