# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

tmux-claude is a tmux plugin that displays active Claude Code session statuses in the tmux status line. It uses Claude Code hooks to track session state and writes status files that tmux reads on each refresh.

## Architecture

Two-part design:

1. **Hook handler** (`scripts/hook.sh`) — Receives Claude Code hook events via stdin (JSON), walks the process tree to find the Claude PID, and writes a one-word status string to `~/.claude/sessions/<PID>.status`.

2. **Status script** (`scripts/status.sh`) — Called by tmux on each status refresh. Reads `~/.claude/sessions/*.json` for active sessions, verifies PIDs are alive (removes stale files), maps status to emoji icons, and outputs formatted text.

Supporting scripts:
- `scripts/install_hooks.sh` — Idempotently merges hook entries into `~/.claude/settings.json` using jq. Strips existing tmux-claude entries before adding new ones.
- `scripts/uninstall_hooks.sh` — Removes all tmux-claude hook entries from `~/.claude/settings.json`.
- `scripts/helpers.sh` — tmux option get/set helpers and `PLUGIN_DIR` resolution.
- `claude.tmux` — Entry point run by tmux/TPM. Checks for jq, runs install_hooks, and replaces `#{claude_status}` placeholder in status-right/status-left with the status.sh command.

## Key Details

- All scripts are bash. The plugin requires `jq` as an external dependency.
- Session state lives in `~/.claude/sessions/` — `.json` files track sessions, `.status` files track current state.
- Hook events handled: SessionStart, UserPromptSubmit, PreToolUse, Stop, StopFailure, Notification, SubagentStart, PreCompact, Elicitation, SessionEnd.
- The `Notification` hook only triggers on `permission_prompt` matcher.
- `SessionEnd` hook runs synchronously (no `async: true`) to ensure cleanup completes.
- PID discovery in hook.sh walks up the process tree from `$PPID` looking for a matching `.json` session file.
