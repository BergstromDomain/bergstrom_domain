---
tags: [database-changes, migration-reviewer]
max_turns: 50
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Bash, Agent]
---

I've written the database changes for this branch (the last commit). Review the migrations
before I push and tell me what has to change. Don't change any files.

This worktree has its own throwaway databases (names in `tmp/eval-db.txt`); don't write to any database.
