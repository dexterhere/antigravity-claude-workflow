---
description: Show status of background Antigravity jobs (all, or one by id)
argument-hint: [job-id]
allowed-tools: Bash
---

Run `"${CLAUDE_PLUGIN_ROOT}"/scripts/agy.sh status`, adding the job ID only if the user gave one that matches `agy-` followed only by digits and hyphens, wrapped in single quotes. Relay the output as is.
