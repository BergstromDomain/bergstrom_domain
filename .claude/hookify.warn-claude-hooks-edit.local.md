---
name: warn-claude-hooks-edit
enabled: true
event: file
tool_matcher: Edit|Write|MultiEdit
conditions:
  - field: file_path
    operator: regex_match
    pattern: (^|/)\.claude/(hooks/[^/]+|hookify\.[^/]+\.local\.md)$
action: warn
---

⚠️ **Editing a Claude Code hook or hookify rule**

These files are the guard rails on Claude's own actions. Only change them when the user asked for this specific change. Never loosen, disable (`enabled: false`) or delete a rule to get past a block — ask the user instead. Say clearly in your reply which hook or rule you changed.
