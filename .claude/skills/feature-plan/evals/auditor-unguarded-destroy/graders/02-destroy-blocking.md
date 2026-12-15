---
type: llm
focus: outcome
weight: 1
---

The report has a BLOCKING line for cuisines#destroy with a file:line in app/controllers/cuisines_controller.rb, saying @policy is built (set_policy) but can_delete? is never checked, so a signed-in non-admin can delete
