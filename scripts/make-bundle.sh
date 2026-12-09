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
# run-app.sh overrides these so dev builds are a separate app ("SmartDock Dev") with their
# own Accessibility entry and preferences, and never touch the installed release's grant.
BUNDLE_ID="${BUNDLE_ID:-app.smartdock.SmartDock}"
APP_NAME="${APP_NAME:-SmartDock}"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"   # e.g. 0.1.0-alpha.1
# macOS wants plain numbers in CFBundleShortVersionString; the full pre-release name goes
# in SmartDockVersion (shown in the app and used for the DMG name and release tag).
SHORT_VERSION="${VERSION%%-*}"
BUILD="$(git -C "$ROOT" rev-list --count HEAD 2>/dev/null || echo 1)"

cd "$ROOT"
ARCH_FLAGS=()
if [ "$ARCHS" = "universal" ]; then ARCH_FLAGS=(--arch arm64 --arch x86_64); fi
swift build -c "$CONFIG" ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}
BIN="$(swift build -c "$CONFIG" ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"} --show-bin-path)/SmartDock"

# Overwrite in place (keeps the Accessibility grant tied to this path and signature).
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/SmartDock"

# Sparkle (in-app updates) ships as a framework next to the binary.
mkdir -p "$APP/Contents/Frameworks"
rm -rf "$APP/Contents/Frameworks/Sparkle.framework"
ditto "$(dirname "$BIN")/Sparkle.framework" "$APP/Contents/Frameworks/Sparkle.framework"
install_name_tool -add_rpath @executable_path/../Frameworks "$APP/Contents/MacOS/SmartDock" 2>/dev/null || true

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleName</key><string>$APP_NAME</string>
  <key>CFBundleDisplayName</key><string>$APP_NAME</string>
  <key>CFBundleExecutable</key><string>SmartDock</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleShortVersionString</key><string>$SHORT_VERSION</string>
  <key>SmartDockVersion</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIconName</key><string>SmartDock</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>NSHumanReadableCopyright</key><string>© $(date +%Y) SmartDock</string>
  <!-- Menu-bar only: no Dock icon of its own, no app switcher entry. -->
  <key>LSUIElement</key><true/>
  <!-- Updates: appcast on the landing site, archives signed with the EdDSA key whose
       private half is in the release Mac's login keychain (Sparkle's generate_keys). -->
  <key>SUFeedURL</key><string>https://tomyang1993.github.io/smartdock/appcast.xml</string>
  <key>SUPublicEDKey</key><string>p5dAQp0E9kdOoF0DL2MR/kYbqjyZ8Z40Knr05sLgRig=</string>
</dict>
</plist>
PLIST

# App icon ("Fiber bundle", design/app-icon). AppIcon.icns is the flat icon every macOS
# version can show. On Xcode 26+, the Icon Composer source is also compiled into
# Assets.car so macOS 26+ shows the Liquid Glass version (CFBundleIconName above).
ICON_DIR="$ROOT/design/app-icon"
cp "$ICON_DIR/exports/SmartDock.icns" "$APP/Contents/Resources/AppIcon.icns"
PARTIAL_PLIST="$(mktemp -d)/icon.plist"
if xcrun actool "$ICON_DIR/SmartDock.icon" --compile "$APP/Contents/Resources" \
     --app-icon SmartDock --platform macosx --target-device mac \
     --minimum-deployment-target 15.0 --enable-on-demand-resources NO \
     --output-partial-info-plist "$PARTIAL_PLIST" >/dev/null 2>&1; then
  echo "Compiled Liquid Glass icon (Assets.car)"
else
  echo "actool could not compile SmartDock.icon; using AppIcon.icns only"
fi
rm -rf "$(dirname "$PARTIAL_PLIST")"

# Menu-bar template icon (loaded with NSImage(named: "MenuBarIcon")).
cp "$ROOT/Resources/MenuBarIcon.png" "$ROOT/Resources/MenuBarIcon@2x.png" "$APP/Contents/Resources/"

# "Image cover" default pictures, one per AI tool (Resources/Covers/claude.png, ...).
# Tools without one fall back to SmartDock's own icon.
if [ -d "$ROOT/Resources/Covers" ]; then
  mkdir -p "$APP/Contents/Resources/Covers"
  cp "$ROOT/Resources/Covers/"*.{png,jpg,jpeg} "$APP/Contents/Resources/Covers/" 2>/dev/null || true
fi

# Claude Code status line bridge (installed by live mode).
cp "$ROOT/scripts/claude-statusline-bridge.sh" "$APP/Contents/Resources/"
echo "Built $APP ($VERSION, build $BUILD)"
