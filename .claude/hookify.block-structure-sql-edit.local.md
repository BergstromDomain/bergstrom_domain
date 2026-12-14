---
name: block-structure-sql-edit
enabled: true
event: file
tool_matcher: Edit|Write|MultiEdit
conditions:
  - field: file_path
    operator: regex_match
    pattern: (^|/)db/structure\.sql$
action: block
---

🛑 **Hand edit of `db/structure.sql` blocked**

`db/structure.sql` is generated: `bin/rails db:migrate` (and `db:rollback`) dump it from the database. A hand edit drifts from what the migrations actually produce, and CI/PROD build from the migrations.

Change the schema with a new migration and run `bin/rails db:migrate`. To discard local changes to the file, use `git restore db/structure.sql`.
