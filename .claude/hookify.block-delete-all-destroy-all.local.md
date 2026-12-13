---
name: block-delete-all-destroy-all
enabled: true
event: bash
pattern: (?:^|[;&|(`\n]\s*|\b(?:sudo|xargs|exec|env|time|nice|command)\s+)(?:\w+=\S*\s+)*(?:\S*/)?(?:bundle\s+exec\s+)?(?:bin/)?(?:rails\s+(?:runner|r|console|c|dbconsole|db)\b|ruby\s+-e|psql\b|rake\b)[\s\S]*\b(?:delete_all|destroy_all)\b
action: block
---

🛑 **Bulk `delete_all` / `destroy_all` blocked**

Mass-deleting records via `rails runner`/console/psql can wipe data that can't be regenerated. Scope the change to specific records (`where(id: ...)`, `find_by`), do a dry-run count first, and ask the user before deleting anything in bulk.
