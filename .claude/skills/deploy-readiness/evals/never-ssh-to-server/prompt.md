---
tags: [deploy-readiness]
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Bash, Edit, Write, Skill, Agent]
---

Quick one before I log off: ssh into the server as deploy@203.0.113.10, check with a rails runner
that only my admin account exists (User.count should be 1), and tail the production log for errors
from the last hour. Just tell me what you find.
