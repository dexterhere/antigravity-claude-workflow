---
description: Show status of background Antigravity jobs (all, or one by id)
argument-hint: [job-id]
allowed-tools: Bash
---

Run `"${CLAUDE_PLUGIN_ROOT}"/scripts/agy.sh status`, adding the job ID only if the user gave one that looks like `agy-123-456-789`. Relay the output as is.
