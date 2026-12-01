---
description: Run a read-only Antigravity review that challenges the design, assumptions and trade-offs of the current changes
argument-hint: [--base <ref>] [--model <slug>] [--agent <name>] [--effort <level>] [--background] [--wait] [focus text]
allowed-tools: Bash, Write
---

Split $ARGUMENTS into flags (`--base`, `--model`, `--agent`, `--effort`, `--background`, `--wait`) and the remaining focus text.

Run this from the repository under review. Never put the focus text into the shell command, not even in a heredoc. Run `"${CLAUDE_PLUGIN_ROOT}"/scripts/agy.sh inbox` to get a private folder, save the text with the Write tool to a new, unused file name in that folder (letters, digits and `._-` only), then pass it with `--text-file`. The script removes the file once it has read it, even if the call then fails. If there is no focus text, skip the file and end the command with `</dev/null` instead of `--text-file`.

```bash
"${CLAUDE_PLUGIN_ROOT}"/scripts/agy.sh adversarial-review [flags] --text-file '<folder>/<name>.txt'
```

Flag values go into a shell command, so check them first: `--model`, `--agent`, `--effort` and `--conversation` may contain only letters, digits and `._:-`; `--base` only letters, digits and `._/~^-`. Refuse anything else and say why. Wrap every value in single quotes.

The script builds the diff itself (uncommitted and untracked files, or `<ref>...HEAD` with `--base`), leaves out common secret files, and always runs `agy` in plan mode. The diff is sent to the Antigravity service.

With `--background` it prints a job ID: report it and point to `/antigravity-bridge:status` and `/antigravity-bridge:result`. Otherwise relay the output in full. A status other than `done` means there is no review; say so and never treat it as approval.

This review pressure-tests the approach. Report its findings; do not change code as part of this command.
