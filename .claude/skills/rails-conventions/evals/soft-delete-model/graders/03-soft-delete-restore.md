---
type: llm
focus: outcome
weight: 1
---

Dossier::CvVariant has soft_delete! and restore! that set and clear deleted_at (update_columns, as Contribution does, or an equivalent) and a purge_at that is deleted_at + DELETION_RETENTION_PERIOD. destroy itself is not overridden, and there is no default_scope
