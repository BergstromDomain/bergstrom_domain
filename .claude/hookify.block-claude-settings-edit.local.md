---
name: block-claude-settings-edit
enabled: true
event: file
tool_matcher: Edit|Write|MultiEdit
conditions:
  - field: file_path
    operator: regex_match
    pattern: (^|/)\.claude/settings(\.local)?\.json$
action: block
---

🛑 **Edit to Claude Code settings blocked** (`.claude/settings.json`, `.claude/settings.local.json`, `~/.claude/settings.json`)

These files hold Claude's own permissions (allow/deny lists) and hook wiring. Claude must not change its own guard rails.

Show the user the exact JSON change you propose and why, and let them apply it themselves.
