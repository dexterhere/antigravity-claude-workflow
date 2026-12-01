---
description: Delegate a task to Antigravity (agy) to investigate a bug, try a fix, or implement something
argument-hint: [--model <slug>] [--agent <name>] [--effort <level>] [--mode accept-edits|auto|plan] [--continue] [--conversation <id>] [--background] [--wait] <task>
allowed-tools: Bash, Write
---

Split $ARGUMENTS into flags and the task text. Never put the task into the shell command, not even in a heredoc. Save it with the Write tool to a new file with an unused name such as `/tmp/agy-text-<random digits>.txt`, then redirect that file to stdin:

```bash
"${CLAUDE_PLUGIN_ROOT}"/scripts/agy.sh rescue [flags] < '/tmp/agy-text-<random digits>.txt'
```

Flag values go into a shell command, so check them first: `--model`, `--agent`, `--effort` and `--conversation` may contain only letters, digits and `._:-`; `--base` only letters, digits and `._/~^-`. Refuse anything else and say why. Wrap every value in single quotes.

Modes (default `accept-edits`, set in `config.json`):

- `plan`: reads and plans only.
- `accept-edits`: may edit files. Shell commands are denied, so it cannot run tests or builds.
- `auto`: also runs commands and can write outside the workspace without asking. Pass it only when the user asked for it for this task.

Never add `--dangerously-skip-permissions`; the script does not accept it.

Resume with `--conversation <id>` (printed with every result) or `--continue` for the most recent conversation. If the user did not say whether to continue, start fresh.

Use `--background` for anything slow and report the job ID. Otherwise relay the output.

A status of `denied` means a needed permission was refused: say which, and ask the user before retrying with `--mode auto`. After any run that could edit, check `git status` and `git diff` and report what actually changed. "Antigravity says it did X" is a claim until you have seen it.
