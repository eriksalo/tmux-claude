#!/usr/bin/env bash
# Idempotently register tmux-claude hooks into ~/.claude/settings.json

set -euo pipefail

PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOK_CMD="$PLUGIN_DIR/scripts/hook.sh"
SETTINGS="$HOME/.claude/settings.json"

if ! command -v jq &>/dev/null; then
    echo "tmux-claude: jq is required but not found" >&2
    exit 1
fi

mkdir -p "$(dirname "$SETTINGS")"
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"

# Build the hooks object to merge
hooks_json=$(cat <<EOF
{
  "SessionStart":     [{"hooks": [{"type": "command", "command": "$HOOK_CMD", "async": true}]}],
  "UserPromptSubmit": [{"hooks": [{"type": "command", "command": "$HOOK_CMD", "async": true}]}],
  "PreToolUse":       [{"hooks": [{"type": "command", "command": "$HOOK_CMD", "async": true}]}],
  "Stop":             [{"hooks": [{"type": "command", "command": "$HOOK_CMD", "async": true}]}],
  "PostToolUseFailure": [{"hooks": [{"type": "command", "command": "$HOOK_CMD", "async": true}]}],
  "Notification":     [{"matcher": "permission_prompt", "hooks": [{"type": "command", "command": "$HOOK_CMD", "async": true}]}],
  "SubagentStart":    [{"hooks": [{"type": "command", "command": "$HOOK_CMD", "async": true}]}],
  "PreCompact":       [{"hooks": [{"type": "command", "command": "$HOOK_CMD", "async": true}]}],
  "Elicitation":      [{"hooks": [{"type": "command", "command": "$HOOK_CMD", "async": true}]}],
  "SessionEnd":       [{"hooks": [{"type": "command", "command": "$HOOK_CMD"}]}]
}
EOF
)

# Merge: for each event, remove any existing tmux-claude entries, then add ours
tmp=$(mktemp)
jq --argjson new_hooks "$hooks_json" '
  .hooks //= {} |
  .hooks |= (
    # First, strip any existing tmux-claude entries from all events
    to_entries | map(
      .value |= map(
        if (.hooks // []) | any(.command | test("tmux-claude")) then empty else . end
      )
    ) | from_entries
  ) |
  # Now merge in the new hooks
  .hooks |= (. as $existing |
    ($new_hooks | to_entries | reduce .[] as $entry ($existing;
      .[$entry.key] = ((.[$entry.key] // []) + $entry.value)
    ))
  )
' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
