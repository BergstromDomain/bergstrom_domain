# Intent: Chronicle snags PR 2 (specs only)

* **Updated:** 2026-12-27
* **Plan doc:** test design in `docs/context-prompts/active/Chronicle_ToDos.md` (TEST DESIGN: refusal specs); PR 1 in `archive/Chronicle_Change_Chronicle_Snags.md` (PR #229)
* **Branch:** `feature/chronicle-snags-specs`

## Goal
Prove every Chronicle write and export action refuses the personas its guards turn away, changing nothing (Snag #157), plus the two gaps PR #229's review left.

## Why now
* Clearing Chronicle's open items before Nik's manual review and the first deployment.

## In scope
* `spec/requests/blog_posts_refusals_spec.rb` (one refusal table); R5 and R6 in `spec/requests/blog_posts_spec.rb`; no app code unless a spec finds a bug (then reported first).

## Out of scope
* Comments and likes on blog posts (covered by their own specs); blog imports.

## Done when
* R1-R7 pass; local CI green; #157 closed after the merge.

## Constraints
* **Permissions / data / privacy:** no behaviour change; personas only.
