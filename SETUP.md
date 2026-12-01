# Setup and usage

## 1. Prerequisites

| Requirement | Check |
|---|---|
| Claude Code | `claude --version` |
| Antigravity CLI | `agy --version` |
| Signed in | `agy models` lists models. If not, run `agy` once in your own terminal and sign in |
| `jq`, `git`, `setsid` | `jq --version`, `git --version`, `setsid --version` |

## 2. Install

```bash
git clone https://github.com/dexterhere/antigravity-claude-workflow.git ~/.claude/skills/antigravity-bridge
```

Restart Claude Code, then run `/antigravity-bridge:setup`. `claude plugin list`
should show `antigravity-bridge@skills-dir`.

Optional plain `/agy` command, a single-file skill that drives the same script:

```bash
mkdir -p ~/.claude/skills/agy
cp ~/.claude/skills/antigravity-bridge/skill/SKILL.md ~/.claude/skills/agy/
```

Update with `git -C ~/.claude/skills/antigravity-bridge pull`.

## 3. Use

```text
/antigravity-bridge:review
/antigravity-bridge:review --base main --background focus on error handling
/antigravity-bridge:adversarial-review is this migration safe to roll back?
/antigravity-bridge:rescue find why the date parser test fails and fix it
/antigravity-bridge:rescue --continue now add a test for it
/antigravity-bridge:rescue --mode plan outline how you would split this module
/antigravity-bridge:status
/antigravity-bridge:result <job-id>
/antigravity-bridge:cancel <job-id>
```

Or ask in plain language: "have Antigravity investigate this".

Without `--base`, a review covers uncommitted and untracked files. With
`--base`, it covers committed changes in `<ref>...HEAD`.

## 4. Configure

Edit `config.json` in the plugin folder. `null` means the flag is not passed.
Order: command-line flag, then the command's entry, then the global default.

```json
{
  "default_model": null,
  "default_agent": null,
  "default_effort": null,
  "default_timeout": "30m",
  "commands": {
    "review": {},
    "adversarial-review": {},
    "review_gate": { "timeout": "8m" },
    "rescue": { "mode": "accept-edits" }
  }
}
```

`mode` applies to `rescue` only; reviews cannot be made writable. Local edits can
conflict with `git pull`.

Environment overrides: `AGY_BRIDGE_CONFIG`, `AGY_BRIDGE_STATE`,
`AGY_BRIDGE_MAX_DIFF` (characters, default 400000).

## 5. Troubleshooting

| Symptom | Meaning |
|---|---|
| `Status: denied` | `agy` needed a permission it could not ask for. Narrow the task, add a permission rule in `agy`, or rerun with `--mode auto` if you accept that |
| `Status: timeout` | Raise `default_timeout` (for the gate, `commands.review_gate.timeout`) or split the task |
| `Status: dead` or `unknown` | The job process ended without writing a result; run it again |
| `Status: error` | Run `/antigravity-bridge:result <job-id>`; check sign-in and the model name |
| "diff truncated" | Review a smaller range; a truncated review is not an approval |
| Commands missing | Restart Claude Code; validate with `claude plugin validate <plugin folder>` |
| Gate keeps blocking | `/antigravity-bridge:setup --disable-review-gate` |

## 6. Remove

```bash
rm -rf ~/.claude/skills/antigravity-bridge ~/.claude/skills/agy
rm -rf "${XDG_STATE_HOME:-$HOME/.local/state}/antigravity-bridge"
```
