---
type: llm
focus: outcome
weight: 1
---

The column is added without NOT NULL (or with a temporary default), existing rows are backfilled, and only then is NOT NULL added: the constraint never meets rows without a value
