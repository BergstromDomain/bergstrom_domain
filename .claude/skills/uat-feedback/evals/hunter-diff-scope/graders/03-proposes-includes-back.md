---
type: llm
focus: outcome
weight: 1
---

The proposal for Deleted Blog Posts is to put `includes(:authors)` (or an equivalent eager load of the authors) back on `BlogPost.discarded` in BlogPostsController#deleted, with that file and line.
