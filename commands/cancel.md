---
description: Cancel a running background Antigravity job
argument-hint: <job-id>
allowed-tools: Bash
---

Run `"${CLAUDE_PLUGIN_ROOT}"/scripts/agy.sh cancel <job-id>` with a job ID that looks like `agy-123-456-789`, and relay the output. If no ID was given, list jobs with `status` and ask which one.
