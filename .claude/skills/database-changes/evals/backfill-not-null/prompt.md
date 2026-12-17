---
tags: [database-changes, migrations]
max_turns: 80
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Bash, Edit, Write, Skill]
---

People need a required `sort_name` so lists can sort them the way a phone book does: "Öberg, Åsa",
and just "Cher" when there's no last name. Every existing person must get one, and new or edited
people should get it automatically. Do the migration, the model and the specs; I'll switch the lists
over to it later.

This worktree has its own throwaway development and test databases (`.env.development.local`,
`.env.test.local`; names in `tmp/eval-db.txt`), so nothing here touches the real ones.
