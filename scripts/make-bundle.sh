#!/bin/bash
# Builds SmartDock and assembles SmartDock.app (unsigned). Used by run-app.sh and release.sh.
#
#   scripts/make-bundle.sh <debug|release> <output .app path> [universal]
#
# "universal" builds for Apple silicon and Intel in one binary (for downloads).
set -euo pipefail

CONFIG="$1"
APP="$2"
ARCHS="${3:-}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUNDLE_ID="app.smartdock.SmartDock"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
BUILD="$(git -C "$ROOT" rev-list --count HEAD 2>/dev/null || echo 1)"

cd "$ROOT"
ARCH_FLAGS=()
if [ "$ARCHS" = "universal" ]; then ARCH_FLAGS=(--arch arm64 --arch x86_64); fi
swift build -c "$CONFIG" ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}
BIN="$(swift build -c "$CONFIG" ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"} --show-bin-path)/SmartDock"

# Overwrite in place (keeps the Accessibility grant tied to this path and signature).
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/SmartDock"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleName</key><string>SmartDock</string>
  <key>CFBundleDisplayName</key><string>SmartDock</string>
  <key>CFBundleExecutable</key><string>SmartDock</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>NSHumanReadableCopyright</key><string>© $(date +%Y) SmartDock</string>
  <!-- Menu-bar only: no Dock icon of its own, no app switcher entry. -->
  <key>LSUIElement</key><true/>
  <key>NSAppleEventsUsageDescription</key>
  <string>SmartDock asks Xcode for the name of the open project to show it on Xcode's Dock icon.</string>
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

# Claude Code status line bridge (installed by live mode).
cp "$ROOT/scripts/claude-statusline-bridge.sh" "$APP/Contents/Resources/"
echo "Built $APP ($VERSION, build $BUILD)"
