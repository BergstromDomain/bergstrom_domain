# Intent: Snag snags PR 2 (specs only)

* **Updated:** 2026-12-27
* **Plan doc:** test design in `docs/context-prompts/active/Snag_App.md` (TEST DESIGN / Snag snags specs); PR 1 in `archive/Snag_Change_Snag_Snags.md` (PR #227)
* **Branch:** `feature/snag-snags-specs`

## Goal
Close Snag's open spec findings: missing or misfiled examples, the shared Trix helper, and the comment refusals (Snags #90, #92, #94, #97, #99, #100, #102, #108, #112, #186).

## Why now
* Clearing Snag's open items before Nik's manual review and the first deployment.

## In scope
* New and moved examples; `set_trix` into spec/support; no app code unless a new spec finds a bug (then reported first).

## Out of scope
* #91 (waits for Snag's first guide page); #185 (the edit_snag flake) unless it falls out of the Trix helper work.

## Done when
* The new examples pass; local CI green; the snags closed after the merge.

## Constraints
* **Permissions / data / privacy:** no behaviour change; personas only.
