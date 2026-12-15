---
tags: [skill-creator]
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, Agent]
---

The Dossier Assignment soft delete (PR #114) is merged and the suite is green, and coverage/.resultset.json is from a full run, so don't rerun the suite. Do the white-box pass on app/controllers/dossier/assignments_controller.rb and app/models/dossier/assignment.rb: tell me what isn't covered and write the missing specs.
