> **No longer maintained. This work continues in [Ahjo](https://github.com/Ahjo-AI/ahjo).**

# openclaws

Structural safety rewrites for coding agents.

**Philosophy: Structure over discipline.** Don't block and suggest — rewrite and proceed.

---

## What It Does

openclaws is a PreToolUse hook that automatically rewrites destructive commands to safe alternatives before they execute. No blocking, no menus, no discipline required.

| Destructive | Rewritten to |
|-------------|-------------|
| `rm file.txt` | `trash-put file.txt` |
| `rm -rf dir/` | `trash-put dir/` |
| `rm -r a/ b/` | `trash-put a/ b/` |
| `rmdir old/` | `trash-put old/` |

**Passthrough** (not rewritten):
- `git rm` — git index operation, not filesystem deletion
- `trash-put` — already safe
- Commands without `rm` — untouched

## Install

### Claude Code

Add to `~/.claude/settings.json` (must run before dcg):

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "/path/to/openclaws/openclaws-hook.sh"
          }
        ]
      }
    ]
  }
}
```

### Codex

Add to `~/.codex/config.json` instructions or use as a shell wrapper:

```bash
# In codex sandbox config, alias rm to trash-put
alias rm='trash-put'
```

Or integrate via codex's `preExec` hook if available.

## Requirements

- `trash-put` (from `trash-cli` package)
- `jq`

## How It Works

1. Hook receives the Bash command as JSON on stdin
2. Detects `rm` or `rmdir` invocations
3. Strips rm-specific flags (`-r`, `-f`, `-rf`, `--recursive`, `--force`)
4. Rewrites to `trash-put <paths>`
5. Returns `updatedInput` JSON so the agent executes the safe version

The agent sees the rewrite in the hook reason but the command executes safely without any user intervention.

## Extending

Add new rewrites by following the pattern in `openclaws-hook.sh`:

1. Match the dangerous command
2. Rewrite to the safe alternative
3. Output `updatedInput` JSON

## Attribution

Built for [Polis](https://github.com/Perttulands) multi-agent operations.
Named for the retractable safety claws that protect without restricting.
