# Intent: Sign-up, Block 5 (production mail and go-live)

* **Updated:** 2026-12-22
* **Plan doc:** `docs/context-prompts/active/BergstromDomain_Feature_Sign_Up_Verification.md`
* **Branch:** `feature/sign-up-production-mail`. Blocks 1-4 merged (PRs #194, #196-#198); this is the last block.

## Goal
Production can send the sign-up emails (Postmark), its links point at bergstromdomain.com, and the go-live records and screenshots are up to date.

## Why now
* Snag #1 is done only when emails can arrive in production; go-live items E1, E2 and the repo side of E3.

## In scope
* postmark-rails and the production mail settings, ignoring production credentials keys, the data guard as a CI job, User Guide screenshots (Chapter 2, Sam's page), the readiness doc, the runbook for Nik.

## Out of scope
* Anything run on production or in Postmark (Nik's, per the runbook); hosting and DNS choices.

## Done when
* The Block 5 cases in TEST DESIGN pass; all CI green including the new data_guard job; after the merge Snag #1 is Done.

## Constraints
* **Permissions:** no access changes.
* **Data:** no migration; no secret in the repo (the token lives in production credentials).
* **Privacy:** screenshots only of personas (example.com).
