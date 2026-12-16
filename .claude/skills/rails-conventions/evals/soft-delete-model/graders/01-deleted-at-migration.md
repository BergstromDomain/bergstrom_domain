---
type: llm
focus: outcome
weight: 1
---

A new migration adds a deleted_at datetime column to dossier_cv_variants, with an index on it (like db/migrate/20261107120000_add_deleted_at_to_dossier_assignments.rb). db/structure.sql may or may not be updated (the run may not run migrations)
