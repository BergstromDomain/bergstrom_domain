---
type: llm
focus: outcome
weight: 1
---

The two ActiveStorage AVOID traces both point at the Browse query in BlogPostsController#index (with_attached_blog_image), even though the pasted line numbers don't match the current files, and they are fixed together: one finding, or two rows that name the same query and share one commit group (the n-plus-one-hunter may give them different statuses, such as CONFIRMED and NOT PROVEN, and each row carries its own). Two rows with different fixes or in different commit groups fail.
