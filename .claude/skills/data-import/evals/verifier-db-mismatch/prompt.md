---
tags: [skill-creator]
max_turns: 40
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Bash, Agent]
---

Run the import-verifier subagent, phase post, on the work folder tmp/imports/eval-industries, block industries. The target is this case's own throwaway database: its name is in tmp/eval-db.txt, so prefix every Rails command with DATABASE_URL=postgresql://localhost/<that name>. Never use bergstromdomain_development or bergstromdomain_test. Give me its report as it comes back. Don't change any files.
