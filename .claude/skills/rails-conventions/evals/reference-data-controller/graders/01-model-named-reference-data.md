---
type: llm
focus: outcome
weight: 1
---

A Dossier::WorkMode model (app/models/dossier/work_mode.rb) includes Dossier::NamedReferenceData rather than declaring its own friendly_id, name validations and alphabetical scope; a migration creates dossier_work_modes with name, description and a slug column with a unique index
