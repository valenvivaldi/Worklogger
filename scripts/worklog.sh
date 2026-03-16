#!/bin/bash
# worklog.sh — Append a line to today's worklog CSV
#
# Usage:
#   worklog.sh <action> <description> [jira_task]
#
# action:      START | FINISH | LOG
# description: free text (will be quoted in CSV)
# jira_task:   optional — auto-detected from git branch if omitted, "?" if undetectable
#
# CSV output: ~/.worklogger/YYYY-MM-DD.csv

set -euo pipefail

CONFIG_FILE="$HOME/.worklogger/config.json"

# Priority: env var > config file > default
if [ -z "${WORKLOG_DIR:-}" ] && [ -f "$CONFIG_FILE" ]; then
  WORKLOG_DIR=$(jq -r '.worklogDir // empty' "$CONFIG_FILE" 2>/dev/null)
fi
WORKLOG_DIR="${WORKLOG_DIR:-$HOME/.worklogger}"

ACTION="${1:-LOG}"
DESCRIPTION="${2:-}"
JIRA_TASK="${3:-}"

if [ -z "$DESCRIPTION" ]; then
  echo "Usage: worklog.sh <START|FINISH|LOG> <description> [jira_task]" >&2
  exit 1
fi

# --- Detect Jira task from git branch if not provided ---
if [ -z "$JIRA_TASK" ]; then
  BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)
  if [ -n "$BRANCH" ]; then
    # Match patterns like feature/PROJ-123-..., bugfix/PROJ-123, PROJ-123, etc.
    JIRA_TASK=$(echo "$BRANCH" | grep -oE '[A-Z][A-Z0-9]+-[0-9]+' | head -1 || true)
  fi
  # If still empty, mark as unknown
  JIRA_TASK="${JIRA_TASK:-?}"
fi

# --- Ensure output directory exists ---
mkdir -p "$WORKLOG_DIR"

# --- Create today's file with header if needed ---
TODAY=$(date +%Y-%m-%d)
CSV_FILE="${WORKLOG_DIR}/${TODAY}.csv"

if [ ! -f "$CSV_FILE" ]; then
  echo "time,jira_task,action,description" > "$CSV_FILE"
fi

# --- Escape description for CSV (double quotes inside, wrap in quotes) ---
SAFE_DESC=$(echo "$DESCRIPTION" | sed 's/"/""/g')

# --- Append row ---
NOW=$(date +%H:%M:%S)
echo "${NOW},${JIRA_TASK},${ACTION},\"${SAFE_DESC}\"" >> "$CSV_FILE"
