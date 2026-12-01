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

cd "$ROOT"
swift build -c "$CONFIG"
BIN="$(swift build -c "$CONFIG" --show-bin-path)/ShinyDock"

# Quit the running copy (bundled or not) before replacing it.
pkill -x ShinyDock 2>/dev/null || true

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/ShinyDock"
VERSION="0.1.$(git rev-list --count HEAD 2>/dev/null || echo 0)"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleName</key><string>ShinyDock</string>
  <key>CFBundleDisplayName</key><string>ShinyDock</string>
  <key>CFBundleExecutable</key><string>ShinyDock</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <!-- Menu-bar only: no Dock icon of its own, no app switcher entry. -->
  <key>LSUIElement</key><true/>
  <key>NSAppleEventsUsageDescription</key>
  <string>ShinyDock asks Xcode for the name of the open project to show it on Xcode's Dock icon.</string>
</dict>
</plist>
PLIST

# App icon: Resources/AppIcon.png (1024 px, rendered from AppIcon.svg) -> AppIcon.icns.
ICONSET="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z $size $size "$ROOT/Resources/AppIcon.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  sips -z $((size * 2)) $((size * 2)) "$ROOT/Resources/AppIcon.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$(dirname "$ICONSET")"

# Menu-bar template icon (loaded with NSImage(named: "MenuBarIcon")).
cp "$ROOT/Resources/MenuBarIcon.png" "$ROOT/Resources/MenuBarIcon@2x.png" "$APP/Contents/Resources/"

# Claude Code status line bridge (installed by the menu's "Connect Claude Code…").
cp "$ROOT/scripts/claude-statusline-bridge.sh" "$APP/Contents/Resources/"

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
