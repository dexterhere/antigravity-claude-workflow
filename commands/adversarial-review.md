---
description: Run a read-only Antigravity review that challenges the design, assumptions and trade-offs of the current changes
argument-hint: [--base <ref>] [--model <slug>] [--agent <name>] [--effort <level>] [--background] [--wait] [focus text]
allowed-tools: Bash
---

Split $ARGUMENTS into flags (`--base`, `--model`, `--agent`, `--effort`, `--background`, `--wait`) and the remaining focus text.

Run this from the repository under review. Put only the flags on the command line. Send the focus text on stdin through a quoted heredoc, so the shell never parses it. If there is no focus text, use `</dev/null` instead of the heredoc.

```bash
"${CLAUDE_PLUGIN_ROOT}"/scripts/agy.sh adversarial-review [flags] <<'AGY_TEXT'
<focus text>
AGY_TEXT
```

The script builds the diff itself (uncommitted and untracked files, or `<ref>...HEAD` with `--base`), leaves out common secret files, and always runs `agy` in plan mode. The diff is sent to the Antigravity service.

With `--background` it prints a job ID: report it and point to `/antigravity-bridge:status` and `/antigravity-bridge:result`. Otherwise relay the output in full. A status other than `done` means there is no review; say so and never treat it as approval.

This review pressure-tests the approach. Report its findings; do not change code as part of this command.
