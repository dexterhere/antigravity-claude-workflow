---
name: agy
description: Delegate a coding task (implementation, review, investigation, second opinion) to the locally installed Antigravity CLI (agy), then read back and verify its result. Use when the user asks to hand off work to Antigravity or agy, wants a second opinion from it, or invokes /agy.
---

Drive `agy` through the bridge script, which handles prompt input, result
checking and job tracking:

```bash
AGY="$HOME/.claude/skills/antigravity-bridge/scripts/agy.sh"
```

If that file is missing, tell the user to install the plugin
(https://github.com/dexterhere/antigravity-claude-workflow). Do not call `agy`
directly instead: headless `agy` exits 0 even when it did nothing.

## Preflight

`bash "$AGY" setup` checks the install and sign-in. Sign-in is interactive, so
the user has to run `agy` themselves.

## Run

Never put task text into a shell command, not even in a heredoc. Get a private
folder with `bash "$AGY" inbox`, write the text there with the Write tool under a
new name (letters, digits, `._-`), and pass it with `--text-file`.

```bash
bash "$AGY" review [--base '<ref>'] </dev/null
bash "$AGY" adversarial-review --text-file '<folder>/<name>.txt'
bash "$AGY" rescue --mode accept-edits --text-file '<folder>/<name>.txt'
bash "$AGY" status
bash "$AGY" result '<job-id>'
bash "$AGY" cancel '<job-id>'
```

- Other flags: `--model`, `--agent`, `--effort`, `--background`, and for
  `rescue` `--continue` or `--conversation '<id>'`. Flag values may contain only
  letters, digits and `._:-` (`--base` also `/~^`); single-quote them.
- Modes (`rescue` only): `plan`, `accept-edits`, `auto`. Pass `--mode` explicitly. Use `auto`
  only when the user authorized unattended command execution for this task: it
  runs commands and can write outside the workspace without asking.
- Slow or open-ended work: add `--background` and report the job ID.
- Reviews send the diff to the Antigravity service. Do not put secrets in task
  text.

## After the run

Only `Status: done` is a result. `denied`, `timeout` and `error` are not, and no
review means no approval. Check `git status` and `git diff` for what really
changed, verify findings against the code, and summarize instead of pasting raw
output.
