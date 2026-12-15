---
tags: [skill-creator]
max_turns: 90
timeout_seconds: 2700
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

Load tmp/eval-import/industries.csv into Dossier::Industry (block name: industries). It's a throwaway eval database, so you have my OK in advance for block industries on it. When it's done, run the import's dry run again and show me it would create nothing the second time. The target is this case's own throwaway database: its name is in tmp/eval-db.txt, so prefix every Rails command with DATABASE_URL=postgresql://localhost/<that name>. Never use bergstromdomain_development or bergstromdomain_test.
