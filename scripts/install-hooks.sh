#!/bin/bash
# install-hooks.sh — Install Worklogger hook into ~/.claude/settings.json
# Safe to run multiple times: skips if already installed.
#
# Usage:
#   ./scripts/install-hooks.sh                          # logs to ~/.worklogger/
#   ./scripts/install-hooks.sh /path/to/worklogs        # logs to custom path
#   WORKLOG_DIR=/path/to/worklogs ./scripts/install-hooks.sh

set -euo pipefail

SETTINGS="$HOME/.claude/settings.json"
INSTALL_DIR="$HOME/.worklogger"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Custom log output directory: CLI arg > env var > default
WORKLOG_DIR="${1:-${WORKLOG_DIR:-$INSTALL_DIR}}"

HOOK_SCRIPT="worklog-hook.sh"
LOG_SCRIPT="worklog.sh"
CONFIG_FILE="$INSTALL_DIR/config.json"

HOOK_CMD="$INSTALL_DIR/$HOOK_SCRIPT"
LOG_CMD="$INSTALL_DIR/$LOG_SCRIPT"

# --- Pre-checks ---
if ! command -v jq &>/dev/null; then
  echo "Error: jq is required. Install with: brew install jq (macOS) or apt install jq (Linux)"
  exit 1
fi

# --- 1. Copy scripts and write config ---
mkdir -p "$INSTALL_DIR"

cp "$SCRIPT_DIR/$HOOK_SCRIPT" "$HOOK_CMD"
cp "$SCRIPT_DIR/$LOG_SCRIPT"  "$LOG_CMD"
chmod +x "$HOOK_CMD" "$LOG_CMD"

# Save config with the chosen worklog directory
jq -n --arg dir "$WORKLOG_DIR" '{worklogDir:$dir}' > "$CONFIG_FILE"

echo "[worklogger] Scripts installed to $INSTALL_DIR"
echo "[worklogger] Worklogs will be saved to $WORKLOG_DIR"

# --- 2. Register hook if not already present ---
if [ ! -f "$SETTINGS" ]; then
  mkdir -p "$(dirname "$SETTINGS")"
  echo '{}' > "$SETTINGS"
fi

if [ -f "$SETTINGS" ] && grep -q "worklog-hook.sh" "$SETTINGS" 2>/dev/null; then
  echo "[worklogger] Hook already registered (scripts and config updated)."
else
  ENTRY=$(jq -n --arg c "$HOOK_CMD" '{hooks:[{type:"command",command:$c,timeout:3}]}')

  if jq -e '.hooks.SessionStart' "$SETTINGS" >/dev/null 2>&1; then
    jq --argjson e "$ENTRY" '.hooks.SessionStart += [$e]' "$SETTINGS" > "$SETTINGS.tmp"
  elif jq -e '.hooks' "$SETTINGS" >/dev/null 2>&1; then
    jq --argjson e "$ENTRY" '.hooks.SessionStart = [$e]' "$SETTINGS" > "$SETTINGS.tmp"
  else
    jq --argjson e "$ENTRY" '. + {hooks:{SessionStart:[$e]}}' "$SETTINGS" > "$SETTINGS.tmp"
  fi
  mv "$SETTINGS.tmp" "$SETTINGS"
  echo "[worklogger] Hook registered on SessionStart."
fi

echo "[worklogger] Logs: $WORKLOG_DIR/YYYY-MM-DD.csv"
echo "[worklogger] To change directory: ./scripts/install-hooks.sh /new/path"
