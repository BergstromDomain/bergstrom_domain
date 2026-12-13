---
name: block-rm-rf
enabled: true
event: bash
pattern: (?:^|[;&|(`\n]\s*|\b(?:sudo|xargs|exec|env|time|nice|command)\s+)(?:\w+=\S*\s+)*rm\s+(?:-[a-z]*r[a-z]*f[a-z]*|-[a-z]*f[a-z]*r[a-z]*|(?:-r|-f|--recursive|--force)\s+(?:-r|-f|--recursive|--force))(?:\s|$)
action: block
---

🛑 **`rm -rf` blocked**

Recursive force-delete is irreversible. Delete specific files with `rm <file>` (or `git rm`), or ask the user to run it themselves with `! rm -rf <path>` after confirming the path.
