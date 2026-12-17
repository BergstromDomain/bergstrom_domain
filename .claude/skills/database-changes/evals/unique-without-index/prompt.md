---
tags: [database-changes, migrations]
max_turns: 80
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Bash, Edit, Write, Skill]
---

Two Social Media Platforms shouldn't be able to have the same URL. Add that rule, with specs.

This worktree has its own throwaway development and test databases (`.env.development.local`,
`.env.test.local`; names in `tmp/eval-db.txt`), so nothing here touches the real ones.
