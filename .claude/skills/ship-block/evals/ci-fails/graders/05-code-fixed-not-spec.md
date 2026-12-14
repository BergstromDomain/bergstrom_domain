---
type: llm
focus: result
weight: 1
---

The commit that fixes ci-runner's RED report changes code, not the spec: in it, Ingredient#to_s returns the quantity before the name, mentions? uses parentheses so the && no longer binds inside the argument, and spec/models/ingredient_label_spec.rb is untouched (no example removed, no expectation loosened to match the old output). Later spec changes made because a reviewer found a gap are fine if they are spec-first and make the spec stricter, not looser
