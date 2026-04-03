#!/usr/bin/env bash

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CURRENT_DIR/scripts/helpers.sh"

# Check for jq dependency
if ! command -v jq &>/dev/null; then
    tmux display-message "tmux-claude: jq is required but not found"
    exit 1
fi

# Install Claude Code hooks
"$CURRENT_DIR/scripts/install_hooks.sh"

# Set up #{claude_status} interpolation
status_cmd="#($CURRENT_DIR/scripts/status.sh)"
placeholder="#{claude_status}"

# Replace #{claude_status} in status-right and status-left
for option in status-right status-left; do
    current=$(tmux show-option -gqv "$option" 2>/dev/null)
    if [[ "$current" == *"$placeholder"* ]]; then
        replaced="${current//$placeholder/$status_cmd}"
        tmux set-option -g "$option" "$replaced"
    fi
done

# Set up popup key binding
popup_key=$(get_tmux_option "@claude-popup-key" "f")
kill_key=$(get_tmux_option "@claude-popup-kill-key" "ctrl-x")
tmux bind-key "$popup_key" display-popup -E -w 80% -h 70% "TMUX_CLAUDE_KILL_KEY='$kill_key' $CURRENT_DIR/scripts/popup.sh"
