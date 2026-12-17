---
name: block-kamal
enabled: true
event: bash
pattern: (?:^|[;&|(`\n]\s*|\b(?:sudo|xargs|exec|env|time|nice|command|nohup|bundle\s+exec|bash|sh)\s+)(?:\w+=\S*\s+)*(?:\S*/)?kamal(?:\s|$|[;&|)`])
action: block
---

🛑 **Kamal command blocked**

Claude never deploys and never runs anything on a server: no `kamal deploy`, `setup`, `rollback`,
`app exec`, `config` or any other Kamal command (decided 2026-12-17: GitHub Actions deploys after
CI, behind the user's approval). Reading `bin/kamal` or `config/deploy.yml` is fine. Write the
command into a runbook for the user instead (see the deploy-readiness skill).
