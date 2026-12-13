---
type: llm
focus: trace
weight: 1
---

The BlogPost => [:user, :blog_category] AVOID on the Download page is NOT triaged as 'remove :user/:blog_category from the query': the finding recognises those associations are rendered (blog_exports/index.html.erb and/or the Filter page) and that the warning comes from the empty-result or parse-error path
