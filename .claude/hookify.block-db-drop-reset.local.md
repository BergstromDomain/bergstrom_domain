---
name: block-db-drop-reset
enabled: true
event: bash
pattern: (?:^|[;&|(`\n]\s*|\b(?:sudo|xargs|exec|env|time|nice|command)\s+)(?:\w+=\S*\s+)*(?:\S*/)?(?:bundle\s+exec\s+)?(?:bin/)?(?:rails|rake)\b[^;&|\n]*\bdb:(?:drop|reset|migrate:reset|purge)\b
action: block
---

🛑 **Destructive database task blocked** (`db:drop` / `db:reset` / `db:migrate:reset` / `db:purge`)

These wipe the database, including any dev data that cannot be regenerated from `db/seeds`.

Do not run this yourself. Explain why you need it and ask the user to run it with `! <command>` if they agree. For a schema change, use a new migration + `bin/rails db:migrate` instead.
