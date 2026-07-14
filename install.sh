#!/usr/bin/env bash
# pawline installer / updater (macOS / Linux)
# https://github.com/Bonny07/pawline
#
# One-liner (fresh install or update):
#   curl -fsSL https://raw.githubusercontent.com/Bonny07/pawline/master/install.sh | bash
#
# Or from a cloned repo:
#   ./install.sh
set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/Bonny07/pawline/master"
CLAUDE_DIR="$HOME/.claude"
TARGET="$CLAUDE_DIR/statusline.sh"

mkdir -p "$CLAUDE_DIR"

# Prefer the local copy when running from a clone; otherwise download latest.
SRC_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]:-}" ]; then
  SRC_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
fi
if [ -n "$SRC_DIR" ] && [ -f "$SRC_DIR/statusline.sh" ]; then
  cp "$SRC_DIR/statusline.sh" "$TARGET"
  echo "Installed statusline.sh from local clone -> $TARGET"
else
  curl -fsSL "$REPO_RAW/statusline.sh" -o "$TARGET"
  echo "Downloaded latest statusline.sh -> $TARGET"
fi
chmod +x "$TARGET"

command -v jq >/dev/null 2>&1 || echo "NOTE: the status line needs jq at runtime (brew install jq / apt install jq)."

# Wire up settings.json only when statusLine is not configured yet.
SETTINGS="$CLAUDE_DIR/settings.json"
CMD="bash $TARGET"

if [ -f "$SETTINGS" ]; then
  if grep -q '"statusLine"' "$SETTINGS"; then
    echo "settings.json already has a statusLine entry - left untouched."
  elif command -v jq >/dev/null 2>&1; then
    tmp=$(mktemp)
    jq --arg cmd "$CMD" '.statusLine = {type: "command", command: $cmd}' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
    echo "Added statusLine to settings.json."
  else
    echo "Add this to $SETTINGS yourself:"
    echo "  \"statusLine\": { \"type\": \"command\", \"command\": \"$CMD\" }"
  fi
else
  printf '{\n  "statusLine": {\n    "type": "command",\n    "command": "%s"\n  }\n}\n' "$CMD" > "$SETTINGS"
  echo "Created settings.json with statusLine."
fi

echo "Done. The status line appears on your next interaction with Claude Code."
