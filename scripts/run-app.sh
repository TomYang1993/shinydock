#!/bin/bash
# Build SmartDock, wrap it in ~/Applications/SmartDock Dev.app, sign it, and (re)open it.
#
#   ./scripts/run-app.sh            # release build
#   ./scripts/run-app.sh debug      # debug build
#
# Accessibility is granted to "SmartDock Dev" itself (not Xcode/Terminal). macOS remembers the
# grant across rebuilds only if every build is signed with the same certificate, so this
# script uses your "Apple Development" identity when you have one (Xcode > Settings >
# Accounts creates it). Without one it falls back to ad-hoc signing, and you may need to
# switch SmartDock Dev off and on in the Accessibility list after each rebuild.
set -euo pipefail

CONFIG="${1:-release}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# A separate app from the release: its own name, bundle ID, Accessibility entry and
# preferences. It shares config.json (connected apps) with the installed copy.
APP="$HOME/Applications/SmartDock Dev.app"
export BUNDLE_ID="app.smartdock.SmartDock.dev"
export APP_NAME="SmartDock Dev"

# Quit every running copy (this dev build and the installed one) before replacing it: two
# copies would draw two overlays on the same Dock icons.
pkill -x SmartDock 2>/dev/null || true
# Dev builds used to be ~/Applications/SmartDock.app under the release's bundle ID.
if [ -d "$HOME/Applications/SmartDock.app" ]; then
  mv "$HOME/Applications/SmartDock.app" "$HOME/.Trash/SmartDock-dev-$(date +%s).app"
  echo "Moved the old dev SmartDock.app to the Trash."
fi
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
  echo "If chips stop after a rebuild, toggle SmartDock Dev off/on in Privacy & Security > Accessibility."
  "$ROOT/scripts/sign-sparkle.sh" "$APP" -
  codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
fi

# Make Finder/Dock pick up a changed icon.
touch "$APP"
open "$APP"
echo "Opened $APP"
