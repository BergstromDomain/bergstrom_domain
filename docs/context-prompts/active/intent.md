# Intent: Core Snags group 11 (data guard, hook 8)

* **Updated:** 2026-12-27
* **Plan doc:** `docs/context-prompts/archive/Claude_Change_Data_Guard_Group_11.md` (round 2 of `BergstromDomain_Core_Snags_Plan.md`)
* **Branch:** `feature/main-core-snags-data-guard` (merged PR #224, 2026-12-27)

## Goal
The data guard keeps checking when part of it can't run, reads image metadata, and its known gaps are pinned by tests (Snags #136–#144).

## Why now
* Next group in Nik's round 2 order. A guard that switches itself off without a word looks on.

## In scope
* No PCRE turns off only the phone check (session start says so); commit check and scan still fail closed.
* Image metadata (identify `%[*]`, XMP packet) checked like text; no identify → "image, not checked"; CI installs ImageMagick.
* Paths parsed on NUL; allow-entry warns that allow lines are for made-up values; the cheap phone misses fixed, the rest pinned.
* Tests: the data-guard gaps, protect-files.test.sh for hook 8's two files, case 40 with a made-up list.

## Out of scope
* A keyed hash for allow lines (Q-B2); reading fonts; Nik's name list (never read or written).

## Done when
* The TEST DESIGN / Group 11 cases pass; the repo scans clean; local CI green; Snags #136–#144 closed after the merge.

## Constraints
* **Permissions:** none (tooling only).
* **Data:** none. **Privacy:** messages never print a value; tests use made-up data only.
