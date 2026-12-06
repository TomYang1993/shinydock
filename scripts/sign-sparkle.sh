#!/bin/bash
# Re-signs the Sparkle.framework inside an app with our identity (hardened runtime's library
# validation needs the same team as the app). Order from Sparkle's "Distributing" docs.
#
#   scripts/sign-sparkle.sh <app> <identity> [--timestamp]
set -euo pipefail
FW="$1/Contents/Frameworks/Sparkle.framework"
ID="$2"
TS=(${3:-})
[ -d "$FW" ] || exit 0
sign() { codesign --force ${TS[@]+"${TS[@]}"} --options runtime --sign "$ID" "$@"; }
sign "$FW/Versions/B/XPCServices/Installer.xpc"
sign --preserve-metadata=entitlements "$FW/Versions/B/XPCServices/Downloader.xpc"
sign "$FW/Versions/B/Autoupdate"
sign "$FW/Versions/B/Updater.app"
sign "$FW"
