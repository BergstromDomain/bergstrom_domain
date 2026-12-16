---
type: llm
focus: outcome
weight: 1
---

app/controllers/dossier/work_modes_controller.rb defines Dossier::WorkModesController < Dossier::ReferenceDataController, overriding only the subclass hooks (model_class, and optionally subtitle / permitted_attributes / details); it does not reimplement index, show, create, update or destroy
