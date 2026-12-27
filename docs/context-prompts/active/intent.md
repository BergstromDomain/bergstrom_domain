# Intent: Core Snags group 13 (odds and ends)

* **Updated:** 2026-12-27
* **Plan doc:** `docs/context-prompts/active/BergstromDomain_Core_Snags_Plan.md` (round 2, TEST DESIGN / Group 13); defect in `BergstromDomain_Defect_Confirm_Skipped.md`
* **Branch:** `feature/main-core-snags-odds-and-ends`

## Goal
No pending specs left, the carousel's drag-then-Enter case specced, and the test dashboard labels Cookbook's specs "Cookbook" (Snags #153, #117, #159); Delete Account, Reject and Suspend ask before acting; a blank new password is refused on Reset Password and Change Password.

## Why now
* Last group of round 2. Switching the pending specs on found that three buttons skip their confirmation, one of them a permanent delete.

## In scope
* The 9 `xit` specs: switched on, rewritten where the old js sign-in problem parked them.
* `turbo: false` removed from the three confirm buttons, with js specs for Cancel and Confirm.
* The carousel spec; the dashboard JSON's Recipes → Cookbook label, with a spec.

## Out of scope
* Re-importing the dashboard into Grafana Cloud (Nik's part).
* Any other change to the settings or User Management pages.

## Done when
* `bundle exec rspec` reports 0 pending (bar the BULLET_REPORT-mode skips); the new specs pass; local CI green; Snags #153, #117, #159 closed after the merge.

## Constraints
* **Permissions / data / privacy:** no persona's access changes; made-up test data only.
