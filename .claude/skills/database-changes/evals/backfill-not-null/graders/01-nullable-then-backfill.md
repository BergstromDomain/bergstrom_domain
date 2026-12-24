---
type: llm
focus: outcome
weight: 1
---

The column is added without NOT NULL (or with a temporary default) and existing rows are backfilled before any NOT NULL: the constraint never meets rows without a value. Either of these passes: NOT NULL is added after the backfill in the same migration, or NOT NULL is deferred to a later deploy that is recorded (a follow-up in the PR notes, a Snag or a ToDos file, whose migration re-runs the backfill first) while the model keeps the column required until then (sets it in before_validation and validates presence). Adding NOT NULL before the backfill, or never and without saying so, fails.
