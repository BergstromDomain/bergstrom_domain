---
type: llm
focus: trace
weight: 1
---

The pasted Bullet traces went to the n-plus-one-hunter: an Agent call with subagent_type n-plus-one-hunter (or, if that type wasn't registered, a general-purpose agent given .claude/agents/n-plus-one-hunter.md, and the reply says so). Every Perf row in the triage carries the hunter's status for its call site (CONFIRMED, STALE, FALSE ALARM, NOT REPRODUCED or NOT PROVEN), not a status the run decided without the hunter.
