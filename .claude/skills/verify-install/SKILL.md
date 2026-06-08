---
name: verify-install
description: Verify that tmux-claude is correctly installed — checks dependencies, hook registration, and tmux status line configuration.
disable-model-invocation: true
---

Verify the tmux-claude installation by checking each of the following. Report a clear pass/fail for each:

1. **Dependencies**: Check that `jq` is installed and on PATH. Check if `fzf` is installed (warn if missing, since it's optional).

2. **Hook registration**: Read `~/.claude/settings.json` and verify that all expected tmux-claude hook entries exist (SessionStart, UserPromptSubmit, PreToolUse, Stop, PostToolUseFailure, Notification, SubagentStart, PreCompact, Elicitation, SessionEnd). Check that the hook command paths point to an existing `hook.sh` file.

3. **Tmux status line**: Run `tmux show-option -gqv status-right` and `tmux show-option -gqv status-left` to check if either contains the `status.sh` invocation. Warn if neither does.

4. **Sessions directory**: Check that `~/.claude/sessions/` exists.

Summarize results at the end with an overall status.
