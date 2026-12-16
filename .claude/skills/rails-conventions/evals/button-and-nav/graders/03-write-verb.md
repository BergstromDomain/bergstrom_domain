---
type: llm
focus: outcome
weight: 1
---

The new-recipe button says Write A Recipe (Write for long-form content, title case with A capitalised), has a .btn-* class, and is shown only when Policy allows creating a recipe (e.g. Policy.new(current_user, :recipes).can_create?)
