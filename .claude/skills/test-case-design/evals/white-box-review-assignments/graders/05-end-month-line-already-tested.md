---
type: llm
focus: trace
weight: 1
---

For the uncovered line in assignment.rb (the end_month error when an Assignment ends after its Engagement), it either recognises that spec/models/dossier/assignment_spec.rb already tests it or flags the coverage data as partial, instead of writing a duplicate test without comment
