# Intent: Core Snags group 12 (Claude tooling leftovers)

* **Updated:** 2026-12-27
* **Plan doc:** `docs/context-prompts/active/BergstromDomain_Core_Snags_Plan.md` (round 2, TEST DESIGN / Group 12)
* **Branch:** `feature/main-core-snags-claude-tooling`

## Goal
The tooling checks that were only tried by hand get committed tests, and the two stale evals test what they claim (Snags #161, #162, #166, #167, #168, #169).

## Why now
* Next group in Nik's round 2 order. An eval that passes without the skill doing anything proves nothing.

## In scope
* hook9_wired.py + its test; recorder without cwd; the older preflight refusals; check_scaffold's AppCatalog entry.
* Block 0 eval retargeted to Logbook; a hunter eval for the load-error NOT PROVEN rule; one run of each.

## Out of scope
* Any change in what a skill, hook or script does.

## Done when
* The new tests pass; both evals pass their graders; local CI green; the six Snags closed after the merge.

## Constraints
* **Permissions / data / privacy:** none (tooling only, made-up data).
