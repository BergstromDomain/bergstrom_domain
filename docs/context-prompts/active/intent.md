# Intent: Occasions snags PR 1

* **Updated:** 2026-12-28
* **Plan doc:** `docs/context-prompts/active/Occasions_Change_Occasions_Snags.md` (test cases O1-O16)
* **Branch:** `feature/occasions-snags-fixes`

## Goal
Occasions shows each viewer only what they may see, refuses forms they can't save, and its dates, filters and Download → Import agree (Snags #84-#89, #155, #164, #165, plus import matching only the importer's own records).

## Why now
* Clearing Occasions' open items before Nik's manual review and the first deployment.

## In scope
* The fixes in the Change doc's Wanted 1-9; User Guide pages for Filter and Import / Download.

## Out of scope
* #2 and #3 (new features, after the deployment); refusal specs #158 and #163 (PR 2, specs only).

## Done when
* O1-O16 pass; local CI green; the snags closed after the merge.

## Constraints
* **Permissions / data / privacy:** no persona gains an action; Uno loses forms they couldn't save; nobody sees events or people they can't open. No data changes.
