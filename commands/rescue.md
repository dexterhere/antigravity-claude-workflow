---
description: Delegate a task to Antigravity (agy) to investigate a bug, try a fix, or implement something
argument-hint: [--model <slug>] [--agent <name>] [--effort <level>] [--mode accept-edits|auto|plan] [--continue] [--conversation <id>] [--background] [--wait] <task>
allowed-tools: Bash, Write
---

Split $ARGUMENTS into flags and the task text. Never put the task into the shell command, not even in a heredoc. Run `"${CLAUDE_PLUGIN_ROOT}"/scripts/agy.sh inbox` to get a private folder, save the text with the Write tool to a new, unused file name in that folder (letters, digits and `._-` only), then pass it with `--text-file`. The script removes the file once it has read it, even if the call then fails.

```bash
"${CLAUDE_PLUGIN_ROOT}"/scripts/agy.sh rescue [flags] --text-file '<folder>/<name>.txt'
```

Flag values go into a shell command, so check them first: `--model`, `--agent`, `--effort` and `--conversation` may contain only letters, digits and `._:-`; `--base` only letters, digits and `._/~^-`. Refuse anything else and say why. Wrap every value in single quotes.

Modes (default `accept-edits`, set in `config.json`):

- `plan`: reads and plans only.
- `accept-edits`: may edit files. Shell commands are denied unless the user's own `agy` permission rules allow them, so tests and builds usually cannot run.
- `auto`: also runs many commands, and can create files outside the workspace, without asking. Actions that would still need approval are denied. Pass it only when the user asked for it for this task.

The user's `agy` permission rules and settings apply on top of every mode.

Never add `--dangerously-skip-permissions`; the script does not accept it.

Resume with `--conversation <id>` (printed with every result) or `--continue` for the most recent conversation. If the user did not say whether to continue, start fresh.

Use `--background` for anything slow and report the job ID. Otherwise relay the output.

A status of `denied` means a needed permission was refused: say which, and ask the user before retrying with `--mode auto`. After any run that could edit, check `git status` and `git diff` and report what actually changed. "Antigravity says it did X" is a claim until you have seen it.
