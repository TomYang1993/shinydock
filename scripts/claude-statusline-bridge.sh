#!/bin/bash
# Claude Code statusLine bridge for SmartDock.
#
# Claude Code pipes a JSON blob to its statusLine command after each response. For Pro/Max
# plans it includes `rate_limits.five_hour` / `rate_limits.seven_day` with `used_percentage`
# and `resets_at` (documented: https://code.claude.com/docs/en/statusline). This script saves
# that object to a file SmartDock watches. No Keychain, no token, no network.
#
# Install in ~/.claude/settings.json:
#   "statusLine": {"type": "command", "command": "~/projects/shinydock/scripts/claude-statusline-bridge.sh"}
# To keep an existing status line, pass its command as the first argument:
#   "command": "~/projects/shinydock/scripts/claude-statusline-bridge.sh 'npx ccusage statusline'"
set -u
input="$(cat)"
out="$HOME/Library/Application Support/SmartDock/claude-usage.json"

if command -v jq >/dev/null 2>&1; then
  limits="$(printf '%s' "$input" | jq -c '.rate_limits // empty' 2>/dev/null)"
  if [ -n "$limits" ]; then
    mkdir -p "$(dirname "$out")"
    tmp="$out.tmp.$$"
    printf '{"updated_at":%s,"rate_limits":%s}\n' "$(date +%s)" "$limits" > "$tmp" && mv -f "$tmp" "$out"
  fi
fi

if [ $# -gt 0 ] && [ -n "$1" ]; then
  # Chain to the user's previous status line so nothing visible changes.
  printf '%s' "$input" | /bin/sh -c "$1"
elif command -v jq >/dev/null 2>&1; then
  printf '%s' "$input" | jq -r '[.model.display_name // "Claude",
      (if .rate_limits.five_hour then "5h \(.rate_limits.five_hour.used_percentage | floor)%" else empty end),
      (if .rate_limits.seven_day then "wk \(.rate_limits.seven_day.used_percentage | floor)%" else empty end)]
    | join(" · ")' 2>/dev/null
fi
