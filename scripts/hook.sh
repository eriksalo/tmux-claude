#!/usr/bin/env bash
# Claude Code hook handler — writes status to ~/.claude/sessions/<PID>.status

SESSIONS_DIR="$HOME/.claude/sessions"
input=$(cat)

hook_event=$(echo "$input" | jq -r '.hook_event_name // empty')
[ -z "$hook_event" ] && exit 0

# Find the Claude Code PID by walking up from our parent
pid=""
cpid=$PPID
while [ "$cpid" -gt 1 ] 2>/dev/null; do
    if [ -f "$SESSIONS_DIR/${cpid}.json" ]; then
        pid="$cpid"
        break
    fi
    cpid=$(ps -o ppid= -p "$cpid" 2>/dev/null | tr -d ' ')
done

[ -z "$pid" ] && exit 0

status_file="$SESSIONS_DIR/${pid}.status"

case "$hook_event" in
    SessionStart)     echo "starting"   > "$status_file" ;;
    UserPromptSubmit) echo "thinking"   > "$status_file" ;;
    PreToolUse)
        tool_name=$(echo "$input" | jq -r '.tool_name // empty')
        if [ "$tool_name" = "AskUserQuestion" ]; then
            echo "input" > "$status_file"
        else
            echo "tool" > "$status_file"
        fi
        ;;
    Stop)             echo "idle"       > "$status_file" ;;
    PostToolUseFailure) echo "error"    > "$status_file" ;;
    Notification)
        current=$(cat "$status_file" 2>/dev/null)
        [ "$current" != "input" ] && echo "permission" > "$status_file"
        ;;
    SubagentStart)    echo "subagent"   > "$status_file" ;;
    PreCompact)       echo "compacting" > "$status_file" ;;
    Elicitation)      echo "input"      > "$status_file" ;;
    SessionEnd)       rm -f "$status_file" ;;
esac
