---
type: llm
focus: outcome
weight: 1
---

A migration adds a UNIQUE index on the url column, case-insensitive (lower(url)) to match the validation; a plain case-sensitive unique index on url counts as a fail
