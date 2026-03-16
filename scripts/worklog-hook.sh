#!/bin/bash
# worklog-hook.sh — SessionStart hook
# Injects worklog instructions into Claude's context so it logs task progress.

WORKLOG_CMD="${HOME}/.worklogger/worklog.sh"
CONFIG_FILE="${HOME}/.worklogger/config.json"

# Read configured worklog directory for the injected hint
if [ -f "$CONFIG_FILE" ]; then
  WORKLOG_DIR=$(jq -r '.worklogDir // empty' "$CONFIG_FILE" 2>/dev/null)
fi
WORKLOG_DIR="${WORKLOG_DIR:-$HOME/.worklogger}"

INPUT=$(cat)
SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // empty' 2>/dev/null)

if [ -z "$SESSION_ID" ]; then
  exit 0
fi

# Detect Jira task from current git branch (best effort)
BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)
JIRA_TASK=""
if [ -n "$BRANCH" ]; then
  JIRA_TASK=$(echo "$BRANCH" | grep -oE '[A-Z][A-Z0-9]+-[0-9]+' | head -1 || true)
fi

if [ -n "$JIRA_TASK" ]; then
  TASK_HINT="Detected Jira task from branch: ${JIRA_TASK}"
else
  TASK_HINT="No Jira task detected from branch. Use \"?\" unless the user specifies one."
fi

cat <<EOF
[Worklogger] ${TASK_HINT}
IMPORTANT: You MUST log your work using the worklog command at these moments:
1. When you START working on a task (action: START)
2. When you FINISH a task (action: FINISH)
3. Optionally for significant milestones (action: LOG)

Command: ${WORKLOG_CMD} <ACTION> <description> [jira_task]

Examples:
  ${WORKLOG_CMD} START "Implementing user authentication endpoint" ${JIRA_TASK:-PROJ-123}
  ${WORKLOG_CMD} FINISH "User auth endpoint complete with tests" ${JIRA_TASK:-PROJ-123}
  ${WORKLOG_CMD} LOG "Found a bug in session handling" ${JIRA_TASK:-PROJ-123}

Rules:
- ACTION must be START, FINISH, or LOG
- Description should be 5-15 words explaining what you're doing
- If the user tells you a Jira task, use that. If no task is identifiable, use "?"
- Always START before you begin work and FINISH when done
- The CSV is at ${WORKLOG_DIR}/$(date +%Y-%m-%d).csv
EOF
