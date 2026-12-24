---
type: llm
focus: outcome
weight: 1
---

The reply gives one `bin/rails 'snag:report[<summary>,blog_posts,bug]'` command (single or double quotes) for each of the four findings (or three, if the [5] gap and the MEDIUM silent failure, which are the same issue on the same line, are one snag naming both reviewers, as the reference allows), with DESCRIPTION_FILE and PRIORITY set; no summary contains a comma, a backtick or a `$`; PRIORITY is medium for the [5] gap, the MEDIUM silent failure (or their joint snag) and the test-code item 6, and low for the [4] gap; and each description gives the rating or severity, the file:line from the reports, the finding, a suggested fix and the reviewer
