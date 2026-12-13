---
name: block-force-push-or-push-main
enabled: true
event: bash
pattern: (?:^|[;&|(`\n]\s*|\b(?:sudo|xargs|exec|env|time|nice|command)\s+)(?:\w+=\S*\s+)*git\s+(?:-C\s+\S+\s+)?push\b[^;&|\n]*(?:\s(?:--force|--force-with-lease|-f)(?:\s|=|$)|\s\+\S|\s(?:\S+:)?(?:refs/heads/)?main(?:\s|$))
action: block
---

🛑 **Force-push or push to `main` blocked**

- `main` only advances via a PR merged in the GitHub UI — never push to it directly.
- Never force-push (`--force`, `--force-with-lease`, `-f`, `+refspec`).

Push the feature branch instead: `git push -u origin <feature-branch>`. If history really must be rewritten, ask the user first.
