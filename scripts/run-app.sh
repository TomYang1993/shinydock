#!/bin/bash
# Build ShinyDock, wrap it in ~/Applications/ShinyDock.app, sign it, and (re)open it.
#
#   ./scripts/run-app.sh            # release build
#   ./scripts/run-app.sh debug      # debug build
#
# Accessibility is granted to "ShinyDock" itself (not Xcode/Terminal). macOS remembers the
# grant across rebuilds only if every build is signed with the same certificate, so this
# script uses your "Apple Development" identity when you have one (Xcode > Settings >
# Accounts creates it). Without one it falls back to ad-hoc signing, and you may need to
# switch ShinyDock off and on in the Accessibility list after each rebuild.
set -euo pipefail

CONFIG="${1:-release}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$HOME/Applications/ShinyDock.app"
BUNDLE_ID="app.shinydock.ShinyDock"

# Quit the running copy (bundled or not) before replacing it.
pkill -x ShinyDock 2>/dev/null || true
"$ROOT/scripts/make-bundle.sh" "$CONFIG" "$APP"

IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null \
  | sed -n 's/.*"\(Apple Development:[^"]*\)".*/\1/p' | head -1)"
if [ -n "$IDENTITY" ]; then
  echo "Signing with: $IDENTITY"
  codesign --force --sign "$IDENTITY" --identifier "$BUNDLE_ID" "$APP"
else
  echo "No 'Apple Development' identity found; signing ad-hoc."
  echo "If chips stop after a rebuild, toggle ShinyDock off/on in Privacy & Security > Accessibility."
  codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
fi

# Make Finder/Dock pick up a changed icon.
touch "$APP"
open "$APP"
echo "Opened $APP"
