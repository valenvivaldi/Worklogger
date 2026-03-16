# Worklogger

Automatic work logging for [Claude Code](https://docs.anthropic.com/en/docs/claude-code). Every time Claude starts a task, it logs what it's doing to a daily CSV file — no manual input needed.

## How it works

Worklogger uses Claude Code's **hooks** system. When a new session starts, a `SessionStart` hook injects instructions into Claude's context telling it to log its work automatically.

Each day produces a single CSV file (`YYYY-MM-DD.csv`) with entries like:

```csv
time,jira_task,action,description
08:30:00,PROJ-123,START,"Implementing user authentication endpoint"
09:15:22,PROJ-123,LOG,"Found edge case in token refresh logic"
09:45:10,PROJ-123,FINISH,"User auth endpoint complete with tests"
10:00:00,PROJ-456,START,"Fix pagination bug on dashboard"
```

### Actions

| Action   | When                            |
|----------|---------------------------------|
| `START`  | Claude begins working on a task |
| `LOG`    | Significant milestone or note   |
| `FINISH` | Task is complete                |

### Jira task detection

If your git branch contains a Jira-style identifier (e.g. `feature/PROJ-123-add-login`), Worklogger detects it automatically. Otherwise it uses `?` as placeholder, or you can tell Claude which task you're working on.

## Requirements

- **macOS** or **Linux**
- **jq** — `brew install jq` (macOS) or `apt install jq` (Linux)
- **Claude Code** — the Anthropic CLI

## Installation

```bash
git clone https://github.com/futit/Worklogger.git
cd Worklogger
./scripts/install-hooks.sh
```

This will:
1. Copy the scripts to `~/.worklogger/`
2. Register the `SessionStart` hook in `~/.claude/settings.json`
3. Default worklog directory: `~/.worklogger/`

### Custom worklog directory

Pass the desired path as an argument:

```bash
./scripts/install-hooks.sh /path/to/your/worklogs
```

Or use an environment variable:

```bash
WORKLOG_DIR=/path/to/your/worklogs ./scripts/install-hooks.sh
```

You can re-run the installer at any time to change the directory — it updates the config without duplicating hooks.

The configuration is stored in `~/.worklogger/config.json`:

```json
{
  "worklogDir": "/path/to/your/worklogs"
}
```

## Recommended: Use with Obsidian

The best way to get value from your worklogs is to point them at an [Obsidian](https://obsidian.md) vault. This gives you:

- **Full-text search** across all your work history
- **Daily notes integration** — CSVs sit alongside your daily notes
- **Graph view** — if you link Jira tasks to notes, you can visualize work patterns
- **Sync** — Obsidian Sync or iCloud keeps your logs available on all devices
- **Dataview queries** — use the [Dataview plugin](https://github.com/blacksmithgu/obsidian-dataview) to build dashboards from your CSV data

### Setup for Obsidian

```bash
# Point worklogs to a folder inside your vault
./scripts/install-hooks.sh ~/Documents/MyVault/Worklogs
```

Example Dataview query to show today's work:

````markdown
```dataview
TABLE time, jira_task, action, description
FROM "Worklogs"
WHERE file.name = date(today)
```
````

### Other good destinations

- **A git-synced folder** — version-control your logs and push them to a private repo
- **A Dropbox/Google Drive folder** — automatic cloud backup
- **A shared team folder** — everyone's logs in one place for standups

## Manual usage

You can also call the worklog script directly:

```bash
~/.worklogger/worklog.sh START "Working on API refactor" PROJ-789
~/.worklogger/worklog.sh LOG "Halfway through migration" PROJ-789
~/.worklogger/worklog.sh FINISH "API refactor complete" PROJ-789
```

## Uninstall

1. Remove the hook entry from `~/.claude/settings.json` (delete the object that references `worklog-hook.sh`)
2. Remove the installed scripts: `rm -rf ~/.worklogger`

## License

MIT
