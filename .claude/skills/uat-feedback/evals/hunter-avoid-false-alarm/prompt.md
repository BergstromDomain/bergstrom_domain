---
tags: [uat-feedback, n-plus-one-hunter]
max_turns: 40
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Bash, Agent]
---

Bullet showed this on Download Blog Posts, after I typed a filter with a typo and then one that matched nothing. Run the n-plus-one-hunter subagent with scope `traces` on it and give me its report as it comes back. Don't change any files.

```
user: nik
AVOID eager loading detected
  BlogPost => [:user, :blog_category]
  Remove from your query: .includes([:user, :blog_category])
Call stack
  /home/nik/src/rails/bergstrom_domain/app/controllers/concerns/blog_post_filterable.rb:15:in 'BlogPostFilterable#compute_filtered_blog_posts'
  /home/nik/src/rails/bergstrom_domain/app/controllers/blog_exports_controller.rb:11:in 'BlogExportsController#index'
```
