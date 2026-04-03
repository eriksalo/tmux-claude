# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

tmux-claude is a tmux plugin that displays active Claude Code session statuses in the tmux status line. It uses Claude Code hooks to track session state and writes status files that tmux reads on each refresh.

## Architecture

Two-part design:

1. **Hook handler** (`scripts/hook.sh`) — Receives Claude Code hook events via stdin (JSON), walks the process tree to find the Claude PID, and writes a one-word status string to `~/.claude/sessions/<PID>.status`.

2. **Status script** (`scripts/status.sh`) — Called by tmux on each status refresh. Reads `~/.claude/sessions/*.json` for active sessions, verifies PIDs are alive (removes stale files), maps status to emoji icons, and outputs formatted text.

3. **Session switcher** (`scripts/popup.sh`) — Opened via `prefix + f` (configurable with `@claude-popup-key`). Lists active sessions, maps each Claude PID to its tmux pane by walking the process tree against `tmux list-panes -a` PIDs, and uses fzf with pane preview for switching. Uses portable flat-string PID lookup (no bash 4+ associative arrays) for macOS compatibility.

Supporting scripts:
- `scripts/install_hooks.sh` — Idempotently merges hook entries into `~/.claude/settings.json` using jq. Strips existing tmux-claude entries before adding new ones.
- `scripts/uninstall_hooks.sh` — Removes all tmux-claude hook entries from `~/.claude/settings.json`.
- `scripts/helpers.sh` — tmux option get/set helpers and `PLUGIN_DIR` resolution.
- `claude.tmux` — Entry point run by tmux/TPM. Checks for jq, runs install_hooks, replaces `#{claude_status}` placeholder in status-right/status-left with the status.sh command, and binds the popup key.

## Key Details

- All scripts are bash. The plugin requires `jq` as an external dependency. `fzf` is optional (needed only for the popup switcher).
- Session state lives in `~/.claude/sessions/` — `.json` files track sessions, `.status` files track current state.
- Hook events handled: SessionStart, UserPromptSubmit, PreToolUse, Stop, StopFailure, Notification, SubagentStart, PreCompact, Elicitation, SessionEnd.
- The `Notification` hook only triggers on `permission_prompt` matcher.
- `SessionEnd` hook runs synchronously (no `async: true`) to ensure cleanup completes.
- PID discovery in hook.sh walks up the process tree from `$PPID` looking for a matching `.json` session file.
- PID-to-pane mapping in popup.sh uses the same tree-walking pattern but matches against tmux pane PIDs from `tmux list-panes -a`.
- The popup key binding defaults to `f` and is configurable via `@claude-popup-key` tmux option. Uses `tmux display-popup -E`.
- Inside the popup, a kill-pane binding (default `ctrl-x`, configurable via `@claude-popup-kill-key`) kills the selected session's tmux pane and reloads the list. The kill key is passed to the script via `TMUX_CLAUDE_KILL_KEY` env var and uses fzf key notation.

## Documentation

When making changes that affect user-facing behavior, configuration, usage, or architecture, update both `README.md` and `CLAUDE.md` to reflect those changes. This includes adding/removing/renaming scripts, changing hook events, modifying status icons, altering key bindings, or changing installation/uninstall steps.
