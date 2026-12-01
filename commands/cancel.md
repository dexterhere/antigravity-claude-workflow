---
description: Cancel a running background Antigravity job
argument-hint: <job-id>
allowed-tools: Bash
---

Run `"${CLAUDE_PLUGIN_ROOT}"/scripts/agy.sh cancel <job-id>` only with a job ID that matches `agy-` followed by digits and hyphens, wrapped in single quotes,, and relay the output. If no ID was given, list jobs with `status` and ask which one.
