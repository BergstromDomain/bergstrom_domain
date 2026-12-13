---
name: block-git-reset-hard
enabled: true
event: bash
pattern: (?:^|[;&|(`\n]\s*|\b(?:sudo|xargs|exec|env|time|nice|command)\s+)(?:\w+=\S*\s+)*git\s+(?:-C\s+\S+\s+)?reset\b[^;&|\n]*\s--hard\b
action: block
---

🛑 **`git reset --hard` blocked**

This discards all uncommitted work, including changes the user has made outside this session. Use `git stash`, `git restore <specific file>`, or a soft/mixed reset, or ask the user first.
