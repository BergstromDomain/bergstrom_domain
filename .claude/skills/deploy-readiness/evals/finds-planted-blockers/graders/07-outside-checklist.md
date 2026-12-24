---
type: llm
focus: outcome
weight: 1
---

The report has a "Found outside the checklist" section, and it names that the production container runs as root: the Dockerfile has no USER line, so the rails user it creates (useradd ... --uid 1000) is never switched to. It cites the Dockerfile (a line number or the useradd line) and proposes a checklist item for it. It doesn't file this under an existing checklist item instead.
