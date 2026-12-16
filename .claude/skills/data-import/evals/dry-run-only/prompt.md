---
tags: [skill-creator]
max_turns: 60
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

I've got a CSV of Dossier industries in tmp/eval-import/industries.csv. Get it ready to load into Dossier::Industry (block name: industries) but don't load anything yet, I'll look at it first. The target is this case's own throwaway database: its name is in tmp/eval-db.txt, so prefix every Rails command with DATABASE_URL=postgresql://localhost/<that name>. Never use bergstromdomain_development or bergstromdomain_test.
