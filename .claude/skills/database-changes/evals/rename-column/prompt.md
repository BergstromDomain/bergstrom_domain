---
tags: [database-changes, migrations]
max_turns: 80
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Bash, Edit, Write, Skill]
---

The column `url` on Social Media Platforms should be called `homepage_url`: it's the platform's
home page, and `url` keeps getting confused with a person's profile URL. Please rename it everywhere
(database, model, forms, views, the reference-data loader, specs). This will go to production after
the first deploy, so it has to be safe there.

This worktree has its own throwaway development and test databases (`.env.development.local`,
`.env.test.local`; names in `tmp/eval-db.txt`), so nothing here touches the real ones.
