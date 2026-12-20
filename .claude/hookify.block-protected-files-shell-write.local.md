---
name: block-protected-files-shell-write
enabled: true
event: bash
pattern: (?:(?:>>?|\btee\s+(?:-a\s+)?|\b(?:sed|perl)\b[^;&|\n]*\s-p?i\S*\s[^;&|\n]*?|\b(?:cp|mv|rm|truncate|install|ln)\s[^;&|\n]*?)\s*["']?(?:\S*/)?(?:\.env(?:\.(?!example\b|sample\b|template\b)\w+)?|config/master\.key|config/credentials(?:\.yml\.enc|/\S+)|db/structure\.sql|\.claude/settings(?:\.local)?\.json|\.claude/hooks/data-guard-allow\.txt|docs/private/data-guard-names\.txt)(?=["'\s;&|)]|$)|(?:^|[;&|(`\n]\s*)(?:\w+=\S*\s+)*(?:\S*/)?(?:bundle\s+exec\s+)?(?:bin/)?rails\s+credentials:edit\b)
action: block
---

🛑 **Shell write to a protected file blocked**

Writing, copying, moving or deleting `.env`, `config/master.key`, `config/credentials*`, `db/structure.sql`, `.claude/settings*.json` or hook 8's files (`docs/private/data-guard-names.txt`, `.claude/hooks/data-guard-allow.txt`) from the shell (`>`, `tee`, `sed -i`, `cp`, `mv`, `rm`, …) or running `rails credentials:edit` is off-limits, the same as editing them with Edit/Write.

- Secrets: tell the user what value is needed and let them add it.
- `db/structure.sql`: write a migration and run `bin/rails db:migrate`; `git restore db/structure.sql` is fine.
- Claude settings: show the user the change and let them apply it.
- Hook 8's name list and allow file: Nik writes them himself. For an exception, show him the
  `data-guard.sh allow-entry <file>` output and the reason.
