#!/usr/bin/env bash
# fzf-based Claude Code session switcher for tmux popup

SESSIONS_DIR="$HOME/.claude/sessions"

# Check dependencies
for cmd in jq fzf; do
    if ! command -v "$cmd" &>/dev/null; then
        echo "$cmd is required but not found" >&2
        exit 1
    fi
done

# Build pane PID lookup (portable, no bash 4+ associative arrays)
PANE_LIST=$(tmux list-panes -a -F '#{pane_pid} #{session_name}:#{window_index}.#{pane_index}')

# Find tmux pane for a given PID by walking up the process tree
find_pane_for_pid() {
    local cpid="$1"
    while [ "$cpid" -gt 1 ] 2>/dev/null; do
        local match
        match=$(echo "$PANE_LIST" | awk -v pid="$cpid" '$1 == pid { print $2; exit }')
        if [ -n "$match" ]; then
            echo "$match"
            return 0
        fi
        cpid=$(ps -o ppid= -p "$cpid" 2>/dev/null | tr -d ' ')
    done
    return 1
}

# Build fzf input lines
# Format: pane_target<TAB>icon dir  session:window.pane
entries=()
for json_file in "$SESSIONS_DIR"/*.json; do
    [ -f "$json_file" ] || continue

    pid=$(jq -r '.pid // empty' "$json_file" 2>/dev/null)
    cwd=$(jq -r '.cwd // empty' "$json_file" 2>/dev/null)
    [ -z "$pid" ] && continue
    kill -0 "$pid" 2>/dev/null || continue

    # Read status
    status_file="$SESSIONS_DIR/${pid}.status"
    status="idle"
    [ -f "$status_file" ] && status=$(cat "$status_file")

    # Map status to icon (same mapping as status.sh)
    case "$status" in
        starting)   icon="🚀" ;;
        thinking)   icon="⏳" ;;
        tool)       icon="🔧" ;;
        idle)       icon="💤" ;;
        error)      icon="❌" ;;
        permission) icon="🔐" ;;
        subagent)   icon="🔧" ;;
        compacting) icon="📦" ;;
        input)      icon="⌨️"  ;;
        *)          icon="❓" ;;
    esac

    dir=$(basename "$cwd")
    pane_target=$(find_pane_for_pid "$pid")

    if [ -n "$pane_target" ]; then
        entries+=("${pane_target}	${icon} ${dir}  ${pane_target}")
    else
        entries+=("NONE	${icon} ${dir}  [detached]")
    fi
done

if [ ${#entries[@]} -eq 0 ]; then
    echo "No active Claude Code sessions"
    read -r -n 1
    exit 0
fi

# Run fzf
selected=$(printf '%s\n' "${entries[@]}" | fzf \
    --with-nth=2.. \
    --delimiter=$'\t' \
    --header="Claude Code Sessions" \
    --preview='
        target=$(echo {} | cut -f1)
        if [ "$target" != "NONE" ]; then
            tmux capture-pane -t "$target" -p -S -50
        else
            echo "(not attached to a tmux pane)"
        fi
    ' \
    --preview-window=right:60%:wrap \
    --no-info \
    --reverse \
    --bind='ctrl-c:abort,esc:abort' \
    --ansi)

[ -z "$selected" ] && exit 0

# Extract pane target (first tab-delimited field)
pane_target=$(echo "$selected" | cut -f1)

if [ "$pane_target" = "NONE" ]; then
    tmux display-message "Session is not in a tmux pane"
    exit 0
fi

# Switch to the pane
tmux switch-client -t "$pane_target"
