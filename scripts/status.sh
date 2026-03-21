#!/usr/bin/env bash
# tmux status line script — shows active Claude Code sessions

SESSIONS_DIR="$HOME/.claude/sessions"
output=""

for json_file in "$SESSIONS_DIR"/*.json; do
    [ -f "$json_file" ] || continue

    pid=$(jq -r '.pid // empty' "$json_file" 2>/dev/null)
    cwd=$(jq -r '.cwd // empty' "$json_file" 2>/dev/null)

    [ -z "$pid" ] && continue

    # Check if PID is alive
    if ! kill -0 "$pid" 2>/dev/null; then
        rm -f "$SESSIONS_DIR/${pid}.status"
        continue
    fi

    status_file="$SESSIONS_DIR/${pid}.status"
    if [ -f "$status_file" ]; then
        status=$(cat "$status_file")
    else
        status="idle"
    fi

    case "$status" in
        starting)   icon="🚀" ;;
        thinking)   icon="⏳" ;;
        tool)       icon="🔧" ;;
        idle)       icon="💤" ;;
        error)      icon="❌" ;;
        permission) icon="🔐" ;;
        subagent)   icon="🔧" ;;
        compacting) icon="📦" ;;
        input)      icon="⌨️" ;;
        *)          icon="❓" ;;
    esac

    dir=$(basename "$cwd")
    entry="${icon} ${dir}"

    if [ -n "$output" ]; then
        output="${output} | ${entry}"
    else
        output="${entry}"
    fi
done

[ -n "$output" ] && echo "$output"
