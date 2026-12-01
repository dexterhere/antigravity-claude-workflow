---
description: Check that the Antigravity CLI is installed and signed in, or turn the review gate on or off
argument-hint: [--enable-review-gate | --disable-review-gate]
allowed-tools: Bash
---

Run `"${CLAUDE_PLUGIN_ROOT}"/scripts/agy.sh setup`, adding one of those two flags only if the user asked for it, and relay its output. If sign-in is missing, ask the user to run `agy` in their own terminal; it needs an interactive sign-in you cannot do for them. Do not install anything without asking.

The review gate is off by default. Before enabling it, tell the user that it sends the uncommitted diff to Antigravity at the end of every turn, spends quota, and can block the turn. Never enable it on your own initiative.
