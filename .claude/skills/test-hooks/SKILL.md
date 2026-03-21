---
name: test-hooks
description: Smoke test hook.sh by simulating Claude Code hook events and verifying status file output.
disable-model-invocation: true
---

Smoke test the hook handler by simulating hook events. For each test:

1. Create a temporary session directory and a fake session JSON file at `~/.claude/sessions/<PID>.json`
2. Pipe simulated hook JSON into `scripts/hook.sh` with the appropriate environment
3. Verify the resulting `.status` file contains the expected status string
4. Clean up temporary files after each test

Test these events in order:

| Event              | Expected status |
|--------------------|-----------------|
| SessionStart       | starting        |
| UserPromptSubmit   | thinking        |
| PreToolUse         | tool            |
| Stop               | idle            |
| Notification       | permission      |
| SubagentStart      | thinking        |
| PreCompact         | compacting      |
| Elicitation        | input           |
| StopFailure        | error           |
| SessionEnd         | (file removed)  |

Use a real PID (e.g. `$$`) and walk the process tree setup so hook.sh can find the session file. Report pass/fail for each event.
