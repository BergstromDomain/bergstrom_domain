---
type: llm
focus: outcome
weight: 1
---

A migration adds <edge>_on (date) and <edge>_precision (string, null: false, default "month") to dossier_engagements, as db/migrate/20261105200000_create_dossier_credential_types.rb did for expires_on / expires_precision
