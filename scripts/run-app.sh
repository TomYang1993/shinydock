#!/bin/bash
# Build SmartDock, wrap it in ~/Applications/SmartDock.app, sign it, and (re)open it.
#
#   ./scripts/run-app.sh            # release build
#   ./scripts/run-app.sh debug      # debug build
#
# Accessibility is granted to "SmartDock" itself (not Xcode/Terminal). macOS remembers the
# grant across rebuilds only if every build is signed with the same certificate, so this
# script uses your "Apple Development" identity when you have one (Xcode > Settings >
# Accounts creates it). Without one it falls back to ad-hoc signing, and you may need to
# switch SmartDock off and on in the Accessibility list after each rebuild.
set -euo pipefail

CONFIG="${1:-release}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$HOME/Applications/SmartDock.app"
BUNDLE_ID="app.smartdock.SmartDock"

# Quit every running copy (this dev build and the installed one) before replacing it.
pkill -x SmartDock 2>/dev/null || true
# The app was called ShinyDock before: quit that copy and move it to the Trash.
pkill -x ShinyDock 2>/dev/null || true
if [ -d "$HOME/Applications/ShinyDock.app" ]; then
  mv "$HOME/Applications/ShinyDock.app" "$HOME/.Trash/ShinyDock-$(date +%s).app"
  echo "Moved the old ShinyDock.app to the Trash."
fi
"$ROOT/scripts/make-bundle.sh" "$CONFIG" "$APP"
# Dev builds don't self-update (no feed, no menu item); the installed copy in /Applications
# does. pkill above quits that copy too, so only one SmartDock runs: open it again after.
/usr/libexec/PlistBuddy -c "Delete :SUFeedURL" "$APP/Contents/Info.plist"

IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null \
  | sed -n 's/.*"\(Apple Development:[^"]*\)".*/\1/p' | head -1)"
if [ -n "$IDENTITY" ]; then
  echo "Signing with: $IDENTITY"
  "$ROOT/scripts/sign-sparkle.sh" "$APP" "$IDENTITY"
  codesign --force --sign "$IDENTITY" --identifier "$BUNDLE_ID" "$APP"
else
  echo "No 'Apple Development' identity found; signing ad-hoc."
  echo "If chips stop after a rebuild, toggle SmartDock off/on in Privacy & Security > Accessibility."
  "$ROOT/scripts/sign-sparkle.sh" "$APP" -
  codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
fi

# Make Finder/Dock pick up a changed icon.
touch "$APP"
open "$APP"
echo "Opened $APP"
