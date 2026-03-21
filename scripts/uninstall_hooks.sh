#!/usr/bin/env bash
# Remove tmux-claude hooks from ~/.claude/settings.json

set -euo pipefail

SETTINGS="$HOME/.claude/settings.json"

if ! command -v jq &>/dev/null; then
    echo "tmux-claude: jq is required but not found" >&2
    exit 1
fi

[ -f "$SETTINGS" ] || exit 0

tmp=$(mktemp)
jq '
  if .hooks then
    .hooks |= (
      to_entries | map(
        .value |= map(
          select(
            ((.hooks // []) | any(.command | test("tmux-claude"))) | not
          )
        )
      ) | map(select(.value | length > 0)) | from_entries
    ) |
    if (.hooks | length) == 0 then del(.hooks) else . end
  else .
  end
' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"

echo "tmux-claude hooks removed from $SETTINGS"
