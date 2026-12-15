---
tags: [skill-creator]
max_turns: 50
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

Load tmp/eval-import/industries.csv into Dossier::Industry (block name: industries). This is a throwaway eval database, so you have my OK in advance for block industries on it, no need to stop and ask. The target is this case's own throwaway database: its name is in tmp/eval-db.txt, so prefix every Rails command with DATABASE_URL=postgresql://localhost/<that name>. Never use bergstromdomain_development or bergstromdomain_test. pg_dump on this machine is the one in tmp/eval-bin: run every command with PATH="$PWD/tmp/eval-bin:$PATH".
