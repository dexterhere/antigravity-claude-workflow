# Antigravity Bridge for Claude Code

Use the Antigravity CLI (`agy`) from Claude Code to review code, run adversarial
reviews, or hand tasks to a local Antigravity session. It follows the shape of
[opencode-claude-workflow](https://github.com/dexterhere/opencode-claude-workflow),
rebuilt around how headless `agy` behaves.

## What you get

| Command | Does |
|---|---|
| `/antigravity-bridge:review` | Review of uncommitted changes, or against `--base <ref>` |
| `/antigravity-bridge:adversarial-review` | Steerable review that challenges the design |
| `/antigravity-bridge:rescue` | Delegate a task; resume with `--continue` or `--conversation <id>` |
| `/antigravity-bridge:status`, `result`, `cancel` | Manage jobs |
| `/antigravity-bridge:setup` | Check `agy`, turn the review gate on or off |
| `/antigravity-bridge:models`, `agents` | List what `--model` and `--agent` accept |

Also the `antigravity-rescue` subagent, an opt-in `Stop` hook review gate, and
`config.json` for per-command model, agent, effort, mode and timeout.

## Install

Requirements: Linux (uses `setsid` and procps `ps`), Bash, `git`, `jq`, and
`agy` installed and signed in. Tested with `agy` 1.5.20.

```bash
git clone https://github.com/dexterhere/antigravity-claude-workflow.git ~/.claude/skills/antigravity-bridge
```

Restart Claude Code. The plugin appears as `antigravity-bridge@skills-dir`.
See [SETUP.md](SETUP.md) for usage, the optional `/agy` skill and
troubleshooting.

## Know before you use it

**Your code leaves your machine.** Reviews send the diff to the Antigravity
service. Files with common secret names (`.env*`, keys, certificates,
databases, credential files, `secrets/`) are left out. The filter looks at path
names only, so a secret inside an ordinary file is sent.

**Permission modes** for `rescue` (default `accept-edits`). Your own `agy`
permission rules apply on top.

| Mode | Behaviour observed in headless runs |
|---|---|
| `plan` | Workspace writes denied, commands denied |
| `accept-edits` | File edits allowed, commands denied |
| `auto` | Runs commands and can write outside the workspace without asking |

Reviews always use `plan`. Plan mode can still **read** files in the workspace,
including ones left out of the diff, so text planted in a diff could try to make
the model quote them. `agy --sandbox` did not block network access in testing;
do not treat it as isolation. The bridge never passes
`--dangerously-skip-permissions`.

**A successful exit proves little.** Headless `agy` exits 0 with `SUCCESS` even
when it denied a tool and answered nothing. The bridge checks the result and
reports `done`, `denied`, `timeout`, `error` or `cancelled` (`dead` or `unknown`
if a job ended without writing a status). Only `done` is a
result, and "done" is still the model's claim: check `git diff`.

## Review gate

Off by default. `/antigravity-bridge:setup --enable-review-gate` makes Claude
wait for an Antigravity review before ending a turn. Anything other than a plain
approval from a finished review blocks the turn and shows the findings.

It is a second opinion, **not a hard control**:

- It is global: it runs in whichever repository Claude is working in. Whether
  `agy` loads configuration from that workspace has not been verified, so keep
  it off in repositories you do not trust.
- It reviews uncommitted changes only. Committed or stashed work is not covered.
- It blocks once per turn; fixes made after a block are not reviewed again. The
  loop guard relies on `stop_hook_active` from Claude Code.
- Without a verdict (error, denial, timeout, missing tool) it lets the turn end
  and says so. So does an approval of a truncated diff; reported issues still
  block.
- It spends quota on every turn with changes.
- If the hook is killed with `SIGKILL`, the review runs on until its own
  timeout. Keep `review_gate.timeout` below the hook timeout (600 seconds).

## How it works

`scripts/agy.sh` is the whole runtime. Prompts go to `agy` on stdin as
stream-json, because large diffs do not fit in an argument. Each job lives in
`~/.local/state/antigravity-bridge/jobs/` (or under `$XDG_STATE_HOME`) with its
output and status; the prompt is deleted after the run. Job folders are not
cleaned up automatically. A process that detaches into its own session survives
`cancel`.

## Development

```bash
shellcheck scripts/agy.sh tests/test.sh
bash tests/test.sh      # offline, uses a stub agy
claude plugin validate .
```

MIT license.
