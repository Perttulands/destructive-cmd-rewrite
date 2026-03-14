#!/bin/bash
# openclaws — Structural safety rewrites for coding agents
# PreToolUse:Bash hook that rewrites destructive commands to safe alternatives.
#
# Philosophy: Structure over discipline.
# Don't block and suggest — rewrite and proceed.
#
# Works with: Claude Code, Codex (via hook integration)
#
# Rewrites:
#   rm <paths>        → trash-put <paths>
#   rm -rf <paths>    → trash-put <paths>
#   rm -r <paths>     → trash-put <paths>
#   rm -f <paths>     → trash-put <paths>
#   rmdir <paths>     → trash-put <paths>

# Guards: skip if trash-put not available or jq missing
if ! command -v trash-put &>/dev/null || ! command -v jq &>/dev/null; then
  exit 0
fi

set -euo pipefail

INPUT=$(cat)
CMD=$(echo "$INPUT" | jq -r '.tool_input.command // empty')

if [ -z "$CMD" ]; then
  exit 0
fi

# Skip if already using trash-put/trash-rm
case "$CMD" in
  trash-put\ *|trash-rm\ *|trash-list*|trash-empty*|trash-restore*) exit 0 ;;
esac

# Skip git rm — that's a git index operation, not filesystem deletion
case "$CMD" in
  *'git rm'*|*'git\ rm'*) exit 0 ;;
esac

REWRITTEN=""

# Match rm commands and rewrite to trash-put
# Handles: rm, rm -f, rm -r, rm -rf, rm -fr, rm -Rf, rm --recursive, rm --force
# Also handles flags mixed with paths: rm -rf /path1 /path2
if echo "$CMD" | grep -qE '(^|&&|;|\|)\s*rm\s'; then
  # Extract the rm invocation and rewrite it
  # Strategy: replace 'rm' with 'trash-put' and strip rm-specific flags
  REWRITTEN=$(echo "$CMD" | sed -E \
    -e 's/(^|&& |; |\| )rm (-[rfRivI]+\s+)*(\s*--recursive\s*)?(\s*--force\s*)?/\1trash-put /g' \
    -e 's/trash-put\s+--no-preserve-root\s+/trash-put /g' \
    -e 's/trash-put\s+--one-file-system\s+/trash-put /g' \
    -e 's/trash-put\s+-+\s+/trash-put /g' \
    -e 's/trash-put\s+$/trash-put/g')

# Match rmdir and rewrite
elif echo "$CMD" | grep -qE '(^|&&|;|\|)\s*rmdir\s'; then
  REWRITTEN=$(echo "$CMD" | sed -E \
    -e 's/(^|&& |; |\| )rmdir (-p\s+)?/\1trash-put /g')
fi

# No rewrite needed
if [ -z "$REWRITTEN" ] || [ "$REWRITTEN" = "$CMD" ]; then
  exit 0
fi

# Build the updated tool_input with all original fields preserved
ORIGINAL_INPUT=$(echo "$INPUT" | jq -c '.tool_input')
UPDATED_INPUT=$(echo "$ORIGINAL_INPUT" | jq --arg cmd "$REWRITTEN" '.command = $cmd')

# Output the rewrite instruction
jq -n \
  --argjson updated "$UPDATED_INPUT" \
  --arg original "$CMD" \
  --arg rewritten "$REWRITTEN" \
  '{
    "hookSpecificOutput": {
      "hookEventName": "PreToolUse",
      "permissionDecision": "allow",
      "permissionDecisionReason": ("openclaws: rm → trash-put (" + $original + " → " + $rewritten + ")"),
      "updatedInput": $updated
    }
  }'
