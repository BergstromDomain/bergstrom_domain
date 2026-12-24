---
name: block-kamal
enabled: true
event: bash
pattern: (?:^|[;&|(`\n]\s*|\b(?:sudo|xargs|exec|env|time|nice|command|nohup|bundle\s+exec|bash|sh|xargs(?:\s+-\S+)*)\s+)(?:\w+=\S*\s+)*(?:\S*/)?kamal(?:\s|$|[;&|)`])|(?:^|[\s;&|(`'"{!=\[])(?:\S*/)?kamal(?::\S+)?["'`)]?(?:\s|\\\n|,)+(?:-\S+(?:\s+[^-\s]\S*)?\s+)*["']?(?:deploy|redeploy|setup|rollback|app|server|accessory|proxy|config|env|secrets|lock|prune|build|registry|init|remove|upgrade|downgrade|audit|details|console|shell|logs|dbc)(?=\s|$|[;&|)`'"])
action: block
---

🛑 **Kamal command blocked**

Claude never deploys and never runs anything on a server: no `kamal deploy`, `setup`, `rollback`,
`app exec`, `config` or any other Kamal command (decided 2026-12-17: GitHub Actions deploys after
CI, behind the user's approval). Reading `bin/kamal` or `config/deploy.yml` is fine. Write the
command into a runbook for the user instead (see the deploy-readiness skill).

It sees the command line only. Writing a Kamal command into a script, binstub, rake task or Kamal
hook is blocked by block-kamal-in-scripts; a plain `ssh` to the server isn't caught (until
`config/deploy.yml` names a real server), so don't write one. The aliases in `config/deploy.yml`
(console, shell, logs, dbc) are listed; a new alias must be added here (the test checks).

This rule also fires on text that merely contains a Kamal command, such as a runbook in a heredoc
or a commit message: write those with the Write tool or `git commit -F <file>`. Its offline tests:
`python3 .claude/hooks/tests/block-kamal.test.py`.
